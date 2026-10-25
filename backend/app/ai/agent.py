"""AI agent orchestrator.

Flow: message → safety layer → Gemini (+ tools) → tool permission layer →
validated backend tools → Gemini synthesis → output safety filter → audit log.

The agent NEVER touches the database directly and NEVER executes a mutating
action without an explicit, separately-confirmed pending action.
"""
import json
import logging
import re
import time as time_module
import uuid
from datetime import datetime, timedelta, timezone
from typing import Any, Dict, List, Optional

from sqlalchemy.orm import Session

from app.ai import prompts, tools as ai_tools
from app.ai.gemini_client import AiUnavailableError, get_gemini_client, parse_json_object
from app.ai.language import detect_language
from app.ai.safety import (
    assess_message, emergency_guidance, enforce_output_safety,
)
from app.auth.dependencies import Actor
from app.core.config import get_settings
from app.core.exceptions import AppError, PermissionDeniedError
from app.models.ai import AiAuditLog, AiConversation, AiMessage, AiToolCall
from app.models.appointments import Appointment
from app.models.hospital import Hospital
from app.models.people import Patient
from app.models.enums import RoleEnum, ToolCallStatus

logger = logging.getLogger("pulseops.agent")

PENDING_ACTION_TTL_MINUTES = 15
MAX_TOOL_ROUNDS = 6


# ---------------- conversation helpers ----------------

def get_or_create_conversation(db: Session, actor: Actor, hospital_id: uuid.UUID,
                               conversation_id: Optional[uuid.UUID] = None) -> AiConversation:
    if conversation_id:
        conversation = db.get(AiConversation, conversation_id)
        if conversation is None:
            raise AppError("Conversation not found.", code="NOT_FOUND")
        if conversation.user_id != actor.user_id:
            raise PermissionDeniedError("This conversation belongs to another user.")
        if conversation.hospital_id != hospital_id:
            raise PermissionDeniedError("Conversations cannot cross hospital boundaries.")
        return conversation
    conversation = AiConversation(user_id=actor.user_id, hospital_id=hospital_id)
    db.add(conversation)
    db.flush()
    return conversation


def conversation_messages(db: Session, actor: Actor, conversation_id: uuid.UUID, limit: int = 40) -> List[AiMessage]:
    conversation = db.get(AiConversation, conversation_id)
    if conversation is None:
        raise AppError("Conversation not found.", code="NOT_FOUND")
    if conversation.user_id != actor.user_id:
        raise PermissionDeniedError("This conversation belongs to another user.")
    return (
        db.query(AiMessage)
        .filter(AiMessage.conversation_id == conversation.id)
        .order_by(AiMessage.created_at)
        .limit(limit)
        .all()
    )


# ---------------- pending actions ----------------

def get_pending_action(db: Session, actor: Actor, conversation_id: uuid.UUID) -> Optional[AiToolCall]:
    tool_call = (
        db.query(AiToolCall)
        .filter(
            AiToolCall.conversation_id == conversation_id,
            AiToolCall.status == ToolCallStatus.PENDING_CONFIRMATION.value,
            AiToolCall.user_id == actor.user_id,
            AiToolCall.expires_at > datetime.now(timezone.utc),
        )
        .order_by(AiToolCall.created_at.desc())
        .first()
    )
    return tool_call


def discard_pending_action(db: Session, actor: Actor, conversation_id: uuid.UUID) -> bool:
    tool_call = get_pending_action(db, actor, conversation_id)
    if tool_call is None:
        return False
    tool_call.status = ToolCallStatus.REJECTED.value
    db.commit()
    return True


def _normalized(text: str) -> str:
    """Normalise Arabic/English confirmation phrases without altering intent."""
    value = (text or "").strip().lower()
    value = re.sub(r"[\u064B-\u065F\u0670\u0640]", "", value)
    value = value.replace("أ", "ا").replace("إ", "ا").replace("آ", "ا")
    value = value.replace("ة", "ه")
    return re.sub(r"\s+", " ", value)


def _looks_like_confirmation(text: str) -> bool:
    value = _normalized(text)
    if not value:
        return False
    if value in {
        "نعم", "اكيد", "تاكيد", "موافق", "تمام", "ماشي", "يلا", "تم",
        "اكمل", "استمر", "yes", "y", "confirm", "confirmed", "ok", "okay",
        "sure", "proceed", "go ahead",
    }:
        return True
    if re.search(r"\b(yes|confirm|confirmed|okay|ok|sure|proceed|go ahead)\b", value):
        return True
    return any(
        phrase in value
        for phrase in ("نعم", "اكد", "تاكيد", "موافق", "تمام", "ماشي", "يلا", "اكمل", "استمر", "وافق")
    )


def _looks_like_pending_rejection(text: str) -> bool:
    value = _normalized(text)
    if value in {"لا", "لأ", "no", "nope", "cancel"}:
        return True
    phrases = (
        "لا اريد", "لا شكرا", "ليس الان", "تراجع", "الغاء الطلب",
        "الغاء طلبي", "الغ طلب", "الغي طلب", "إلغاء الطلب", "إلغاء طلبي",
        "ابقاء", "ابق",
        "احتفظ", "توقف", "وقف", "not now", "cancel the request", "keep my",
        "keep the", "never mind", "stop",
    )
    return any(phrase in value for phrase in phrases)


def _reject_pending_response(
    db: Session, actor: Actor, conversation: AiConversation,
    pending: AiToolCall, user_message: str, started: float, lang: str,
) -> dict:
    action = (pending.result or {}).get("action") or pending.tool_name
    action_ar = {
        "BOOK": "الحجز",
        "CANCEL": "الإلغاء",
        "CANCEL_ALL": "إلغاء جميع المواعيد",
        "RESCHEDULE": "تغيير الموعد",
        "CHECK_IN": "تسجيل الحضور",
    }.get(action, "الطلب")
    action_en = {
        "BOOK": "booking",
        "CANCEL": "cancellation",
        "CANCEL_ALL": "cancel-all",
        "RESCHEDULE": "reschedule",
        "CHECK_IN": "check-in",
    }.get(action, "request")
    pending.status = ToolCallStatus.REJECTED.value
    if lang == "ar":
        content = (
            f"تم التراجع عن طلب {action_ar} ولم يتم تنفيذ أي تغيير. "
            "مواعيدك كما هي، ويمكنني مساعدتك في شيء آخر متى شئت."
        )
    else:
        content = (
            f"The {action_en} request was cancelled and no changes were made to your appointments. "
            "I'm here if you need anything else."
        )
    message = AiMessage(conversation_id=conversation.id, role="assistant", content=content)
    db.add(message)
    conversation.last_message_at = datetime.now(timezone.utc)
    _audit(
        db, actor, conversation, safety=None, intent="pending_action_rejected",
        final_response=content, latency_ms=_latency(started),
        model=get_settings().gemini_model, execution_status="REJECTED",
        tool_requested=pending.tool_name, tool_result={"rejected": True},
    )
    db.commit()
    return _chat_response(
        db, conversation, message, tool_calls=[], degraded=False, lang=lang,
        user_message=user_message, intent=f"rejected_{action}",
    )


def _resolve_hospital_id(db: Session, actor: Actor, requested_hospital_id: Optional[uuid.UUID]) -> uuid.UUID:
    """Patients choose the hospital context explicitly; staff are bound to their
    active hospital. Never trust a patient-supplied hospital for staff accounts."""
    if actor.hospital_role and actor.hospital_id:
        return actor.hospital_id
    if requested_hospital_id:
        hospital = db.get(Hospital, requested_hospital_id)
        if hospital is None or not hospital.is_active:
            raise AppError("Hospital not found.", code="NOT_FOUND")
        return hospital.id
    if actor.hospital_id:
        return actor.hospital_id
    first_active = db.query(Hospital).filter(Hospital.is_active == True).first()
    if first_active:
        return first_active.id
    raise AppError("A hospital must be selected before using the assistant.", code="VALIDATION_ERROR")


# ---------------- main entry ----------------

def handle_chat(
    db: Session, actor: Actor, conversation: AiConversation, user_message: str,
    on_event=None, page_context: Optional[dict] = None,
) -> dict:
    """Run one assistant turn. When ``on_event`` is provided (streaming mode),
    progress events are emitted as ('status'|'delta', payload) tuples while the
    final response is still persisted exactly as in non-streaming mode."""
    started = time_module.monotonic()
    settings = get_settings()
    client = get_gemini_client()
    hospital = db.get(Hospital, conversation.hospital_id)
    hospital_name = hospital.name if hospital else None

    # Deterministic reply language: the user's latest message is the primary
    # signal — not the interface language, not the previous turn.
    lang = detect_language(user_message)

    def _emit(kind: str, data: dict) -> None:
        if on_event:
            try:
                on_event(kind, data)
            except Exception:  # noqa: BLE001 — a broken consumer must never kill the agent
                logger.exception("on_event consumer raised")

    user_msg = AiMessage(conversation_id=conversation.id, role="user",
                         content=user_message[:4000])
    db.add(user_msg)
    db.flush()  # visible to the history query below (session autoflush is off)

    # 1) Safety layer — deterministic + classifier. Runs BEFORE the agent and
    #    cannot be overridden by the model.
    safety = assess_message(user_message)
    if safety.injection_flagged:
        safety_note = AiMessage(
            conversation_id=conversation.id, role="assistant",
            content=(
                "يمكنني المساعدة فقط في خدمات المستشفى. كيف أساعدك بخصوص موعدك أو سياسات المستشفى؟"
                if lang == "ar"
                else "I can only help with hospital operations. How can I assist you with your appointment or a hospital policy question?"
            ),
            safety_flag=True,
        )
        db.add(safety_note)
        _audit(db, actor, conversation, safety=safety, intent="prompt_injection_blocked",
               final_response=safety_note.content, latency_ms=_latency(started),
               model=settings.gemini_model, execution_status="BLOCKED")
        db.commit()
        return _chat_response(
            db, conversation, safety_note, tool_calls=[], degraded=False,
            lang=lang, user_message=user_message, intent="safety_block",
        )

    if safety.is_emergency:
        guidance = emergency_guidance(
            (hospital.settings if hospital else None), hospital_name, lang=lang,
        )
        emergency_msg = AiMessage(
            conversation_id=conversation.id, role="assistant",
            content=guidance["guidance"], safety_flag=True,
        )
        db.add(emergency_msg)
        conversation.last_message_at = datetime.now(timezone.utc)
        _audit(db, actor, conversation, safety=safety, intent="emergency_detected",
               final_response=guidance["guidance"], latency_ms=_latency(started),
               model=settings.gemini_model, execution_status="EMERGENCY_STOP")
        db.commit()
        response = _chat_response(
            db, conversation, emergency_msg, tool_calls=[], degraded=False,
            emergency=guidance, lang=lang, user_message=user_message,
            intent="emergency",
        )
        return response

    # A pending mutating action is confirmed/rejected deterministically. Relying
    # on the model here caused the old loop where every "تأكيد" message prepared
    # another cancellation instead of executing the already-reviewed action.
    pending = get_pending_action(db, actor, conversation.id)
    if pending is not None:
        if _looks_like_confirmation(user_message):
            return handle_confirmation(db, actor, conversation)
        if _looks_like_pending_rejection(user_message):
            return _reject_pending_response(
                db, actor, conversation, pending, user_message, started, lang,
            )

    # 2) Agent loop with tools
    if not client.configured:
        return _degraded_response(db, conversation, started, actor, user_message=user_message, lang=lang)

    # Determine the effective role for the AI assistant context.
    # Staff roles take precedence over PATIENT when both exist.
    all_roles = set(actor.roles)
    if getattr(actor, "is_system_admin", False):
        all_roles.add("SYSTEM_ADMIN")

    staff_priority = (
        "SYSTEM_ADMIN",
        "HOSPITAL_ADMIN",
        "DEPARTMENT_MANAGER",
        "DOCTOR",
        "NURSE",
        "RECEPTIONIST",
    )
    role_key = "PATIENT"
    for r in staff_priority:
        if r in all_roles:
            role_key = r
            break

    actor_is_patient = (role_key == "PATIENT")

    context_payload = _build_context(
        db, conversation, hospital, page_context,
        cross_hospital=actor_is_patient,
    )
    contents = _build_contents(db, conversation, context_payload)

    # Mutating tools only make sense for actors with a patient profile; staff
    # accounts get a read-only toolset so the model never attempts a booking.
    tool_schemas = ai_tools.TOOL_SCHEMAS if actor_is_patient else [
        t for t in ai_tools.TOOL_SCHEMAS if t["name"] not in ai_tools.CONFIRMATION_TOOLS
    ]

    tool_call_infos = []
    citations = []
    pending_action_payload = None
    final_text = None
    execution_status = "COMPLETED"
    intent = None
    last_tool_requested = None
    last_tool_args = None
    last_tool_result = None
    seen_tool_calls: Dict[str, dict] = {}

    try:
        role_overlay = prompts.ROLE_PROMPTS.get(role_key, "").replace(
            "{hospital_name}", hospital_name or "the hospital"
        )

        for _round in range(MAX_TOOL_ROUNDS):
            now_dt = datetime.now()
            weekday_name = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"][now_dt.weekday()]
            today_str = f"{now_dt.strftime('%Y-%m-%d')} ({weekday_name}), current local time: {now_dt.strftime('%H:%M')}"

            if actor_is_patient:
                base_instruction = prompts.SYSTEM_PROMPT.format(
                    hospital_name=hospital_name or "the hospital",
                    today=today_str,
                )
            else:
                base_instruction = prompts.STAFF_SYSTEM_PROMPT.format(
                    hospital_name=hospital_name or "the hospital",
                    today=today_str,
                    role_title=role_key.replace("_", " ").title(),
                )

            candidate = client.generate_stream(
                contents=contents,
                system_instruction=base_instruction + role_overlay,
                tools=[{"functionDeclarations": tool_schemas}],
                on_text=(lambda delta: _emit("delta", {"text": delta})) if on_event else None,
            )
            parts = candidate.get("content", {}).get("parts", [])
            function_calls = [p["functionCall"] for p in parts if "functionCall" in p]
            text = "".join(p.get("text", "") for p in parts if "text" in p).strip()

            if not function_calls:
                default_fallback = (
                    ("كيف يمكنني مساعدتك بخصوص زيارتك للمستشفى؟" if lang == "ar" else "How can I help you with your hospital visit?")
                    if actor_is_patient else
                    ("كيف يمكنني مساعدتك في مهامك وتشغيل المستشفى اليوم؟" if lang == "ar" else "How can I assist you with hospital operations today?")
                )
                final_text = enforce_output_safety(
                    text or default_fallback,
                    lang=lang,
                )
                break

            for call_index, call in enumerate(function_calls):
                tool_name = call.get("name", "")
                arguments = call.get("args") or {}
                last_tool_requested = tool_name
                last_tool_args = arguments
                if intent is None:
                    intent = tool_name

                ctx = ai_tools.ToolContext(db, actor, conversation.hospital_id, conversation.id)

                def _echo_model_turn():
                    # Gemini 3 requires thoughtSignature to be echoed back with
                    # the original functionCall part.
                    if not any(p.get("functionCall", {}).get("name") == tool_name
                               for turn in contents if turn.get("role") == "model"
                               for p in turn.get("parts", [])):
                        contents.append({"role": "model", "parts": parts})

                def _respond(response_payload):
                    fr = {"name": tool_name, "response": response_payload}
                    if call.get("id"):
                        fr["id"] = call["id"]
                    contents.append({"role": "user", "parts": [{"functionResponse": fr}]})

                if tool_name in ai_tools.READ_TOOLS:
                    _emit("status", {"tool_name": tool_name, "phase": "start"})
                    call_key = tool_name + "|" + json.dumps(_jsonable(arguments), sort_keys=True)
                    if call_key in seen_tool_calls:
                        # Model repeated itself: hand back the cached result with
                        # a nudge instead of burning another real call.
                        tool_call_infos.append({"tool_name": tool_name, "status": "CACHED"})
                        last_tool_result = seen_tool_calls[call_key]
                        _echo_model_turn()
                        _respond({
                            "result": _safe_for_model(last_tool_result),
                            "note": "You already ran this exact tool call. Use the result above and move on: "
                                    "either propose the best option to the user or prepare the action.",
                        })
                    else:
                        try:
                            result = ai_tools.execute_read_tool(ctx, tool_name, arguments)
                            seen_tool_calls[call_key] = result
                            last_tool_result = result
                            tool_call_infos.append({"tool_name": tool_name, "status": "EXECUTED"})
                            _emit("status", {"tool_name": tool_name, "phase": "end", "status": "EXECUTED"})
                            if tool_name == "get_hospital_policies":
                                for r in result.get("results", [])[:4]:
                                    citations.append({
                                        "document_id": r["filename"],  # filename is the citation key for UI
                                        "filename": r["filename"],
                                        "page_number": r["page_number"],
                                    })
                            _echo_model_turn()
                            _respond({"result": _safe_for_model(result)})
                        except AppError as e:
                            tool_call_infos.append({"tool_name": tool_name, "status": f"FAILED: {e.code}"})
                            _emit("status", {"tool_name": tool_name, "phase": "end", "status": f"FAILED: {e.code}"})
                            _echo_model_turn()
                            _respond({"error": e.message})
                        except Exception as e:
                            logger.exception("Unexpected error in read tool %s: %s", tool_name, e)
                            tool_call_infos.append({"tool_name": tool_name, "status": "FAILED: ERROR"})
                            _emit("status", {"tool_name": tool_name, "phase": "end", "status": "FAILED"})
                            _echo_model_turn()
                            _respond({"error": f"Error executing tool: {str(e)}"})
                elif tool_name in ai_tools.CONFIRMATION_TOOLS:
                    # Prepare-only: validate now, park for explicit confirmation
                    _emit("status", {"tool_name": tool_name, "phase": "start"})
                    try:
                        prepared = ai_tools.MUTATING_TOOL_FUNCTIONS[tool_name](ctx, **arguments)
                        # Only one pending action can be valid at a time. A new
                        # request supersedes an older review card.
                        previous_pending = get_pending_action(
                            db, actor, conversation.id,
                        )
                        if previous_pending is not None:
                            previous_pending.status = ToolCallStatus.REJECTED.value
                            db.flush()
                        tool_call = AiToolCall(
                            conversation_id=conversation.id, user_id=actor.user_id,
                            hospital_id=conversation.hospital_id, tool_name=tool_name,
                            arguments=arguments, result=prepared,
                            status=ToolCallStatus.PENDING_CONFIRMATION.value,
                            requires_confirmation=True,
                            expires_at=datetime.now(timezone.utc) + timedelta(minutes=PENDING_ACTION_TTL_MINUTES),
                        )
                        db.add(tool_call)
                        db.flush()
                        pending_action_payload = {
                            "action_id": str(tool_call.id),
                            "action": prepared["action"],
                            "summary": prepared["summary"],
                            "expires_at": tool_call.expires_at.isoformat(),
                        }
                        action_name = prepared['action'].lower()
                        if lang == "ar":
                            if action_name == "cancel_all":
                                count_str = f" ({prepared.get('count', '')} مواعيد)" if prepared.get('count') else ""
                                final_text = (
                                    f"تم تحضير طلب إلغاء جميع المواعيد القادمة{count_str}. يرجى مراجعتها والضغط على زر تأكيد الإلغاء أدناه للمتابعة."
                                )
                            else:
                                ar_action = "حجز" if action_name == "book" else ("إلغاء" if action_name == "cancel" else "تعديل")
                                final_text = (
                                    f"تم تحضير طلب {ar_action} الموعد بنجاح. يرجى الضغط على زر التأكيد الظاهر لتنفيذ العملية فوراً."
                                )
                        else:
                            if action_name == "cancel_all":
                                final_text = (
                                    f"Please confirm cancelling all your upcoming appointments ({prepared.get('count', '')}) below. "
                                    "I will only proceed after your explicit confirmation."
                                )
                            else:
                                final_text = (
                                    f"Please confirm the {action_name} action in the app. "
                                    "I will only proceed after you confirm."
                                )
                        last_tool_result = prepared
                        _emit("status", {"tool_name": tool_name, "phase": "end", "status": "PENDING_CONFIRMATION"})
                        break  # stop the loop; wait for confirmation
                    except AppError as e:
                        tool_call_infos.append({"tool_name": tool_name, "status": f"FAILED: {e.code}"})
                        _emit("status", {"tool_name": tool_name, "phase": "end", "status": f"FAILED: {e.code}"})
                        final_text = (
                            f"تعذر إعداد الطلب: {e.message}"
                            if lang == "ar"
                            else f"I couldn't prepare that action: {e.message}"
                        )
                        last_tool_result = {"error": e.message}
                        break
                    except Exception as e:
                        logger.exception("Unexpected error in mutating tool %s: %s", tool_name, e)
                        tool_call_infos.append({"tool_name": tool_name, "status": "FAILED: ERROR"})
                        _emit("status", {"tool_name": tool_name, "phase": "end", "status": "FAILED"})
                        final_text = (
                            "حدث خطأ أثناء إعداد الموعد. هل ترغب في المحاولة في وقت آخر؟"
                            if lang == "ar"
                            else "Something went wrong while preparing that. Would you like to try again?"
                        )
                        last_tool_result = {"error": str(e)}
                        break
                else:
                    tool_call_infos.append({"tool_name": tool_name, "status": "DENIED: unknown tool"})
                    _echo_model_turn()
                    _respond({"error": "Tool not permitted"})
            if final_text is not None:
                break
        else:
            final_text = final_text or (
                "راجعت عدة خيارات. هل يمكنك إخباري بتفاصيل أكثر عن ما تحتاجه؟"
                if lang == "ar"
                else "I've checked several options. Could you tell me a bit more about what you need?"
            )

    except AiUnavailableError as e:
        return _degraded_response(db, conversation, started, actor, str(e), user_message=user_message, lang=lang)

    assistant_msg = AiMessage(
        conversation_id=conversation.id, role="assistant", content=final_text,
        tool_name=last_tool_requested,
        tool_payload={"arguments": _jsonable(last_tool_args)} if last_tool_args else None,
        citations=citations or None,
    )
    db.add(assistant_msg)
    conversation.last_message_at = datetime.now(timezone.utc)
    if conversation.title == "New conversation" and user_message:
        conversation.title = user_message[:60]

    _audit(db, actor, conversation, safety=safety, intent=intent or "chat",
           tool_requested=last_tool_requested, tool_arguments=last_tool_args,
           tool_result=last_tool_result, final_response=final_text,
           latency_ms=_latency(started), model=settings.gemini_model,
           execution_status=execution_status)
    db.commit()
    response = _chat_response(
        db, conversation, assistant_msg, tool_call_infos,
        degraded=False, citations=citations,
        pending_action=pending_action_payload, lang=lang,
        user_message=user_message, intent=intent,
    )
    return response


def handle_confirmation(db: Session, actor: Actor, conversation: AiConversation) -> dict:
    """User pressed Confirm (or typed yes) — execute the validated pending action."""
    started = time_module.monotonic()
    client = get_gemini_client()
    settings = get_settings()
    tool_call = get_pending_action(db, actor, conversation.id)
    if tool_call is None:
        raise AppError("No pending action to confirm.", code="NOT_FOUND")

    ctx = ai_tools.ToolContext(db, actor, conversation.hospital_id, conversation.id)
    try:
        result = ai_tools.run_confirmed_action(ctx, tool_call)
    except AppError as e:
        tool_call.status = ToolCallStatus.FAILED.value
        tool_call.executed_at = datetime.now(timezone.utc)
        _audit(db, actor, conversation, safety=None, intent=f"confirm_{tool_call.tool_name}",
               tool_requested=tool_call.tool_name, tool_arguments=tool_call.arguments,
               tool_result={"error": e.message}, latency_ms=_latency(started),
               model=settings.gemini_model, execution_status=f"FAILED: {e.code}")
        db.commit()
        raise

    tool_call.status = ToolCallStatus.EXECUTED.value
    tool_call.executed_at = datetime.now(timezone.utc)
    tool_call.executed_by = actor.user_id

    last_user_msg = (
        db.query(AiMessage)
        .filter(AiMessage.conversation_id == conversation.id, AiMessage.role == "user")
        .order_by(AiMessage.created_at.desc())
        .first()
    )
    is_ar = detect_language(last_user_msg.content if last_user_msg else "") == "ar"

    appointment = result.get("appointment")
    if result.get("action") == "CANCEL_ALL":
        count = result.get("cancelled_count", 0)
        if is_ar:
            content = f"تم بنجاح إلغاء جميع مواعيدك القادمة ({count} مواعيد). إذا رغبت في حجز موعد جديد في أي وقت، يسعدني مساعدتك!"
        else:
            content = f"All your upcoming appointments ({count}) have been successfully cancelled. Let me know whenever you'd like to book a new appointment!"
    else:
        app_data = appointment or {}
        doc_name = app_data.get("doctor", {}).get("name", "الطبيب" if is_ar else "the doctor")
        appt_date = app_data.get("date", "")
        appt_time = str(app_data.get("start_time", ""))[:5]
        if is_ar:
            summary_text = {
                "BOOK": f"تم تأكيد حجز موعدك بنجاح مع {doc_name} في يوم {appt_date} الساعة {appt_time}.",
                "CANCEL": f"تم إلغاء موعدك مع {doc_name} في يوم {appt_date} الساعة {appt_time}.",
                "RESCHEDULE": f"تم تغيير موعدك بنجاح إلى يوم {appt_date} الساعة {appt_time} مع {doc_name}.",
            }.get(result["action"], "تم تنفيذ العملية بنجاح.")
            content = summary_text
        else:
            summary_text = {
                "BOOK": "Your appointment is booked: {doctor} on {date} at {time}.",
                "CANCEL": "Your appointment with {doctor} on {date} at {time} has been cancelled.",
                "RESCHEDULE": "Your appointment has been moved to {date} at {time} with {doctor}.",
            }.get(result["action"], "Done.")
            content = summary_text.format(doctor=doc_name, date=appt_date, time=appt_time)

    message = AiMessage(conversation_id=conversation.id, role="assistant", content=content)
    db.add(message)
    conversation.last_message_at = datetime.now(timezone.utc)
    _audit(db, actor, conversation, safety=None, intent=f"confirm_{tool_call.tool_name}",
           tool_requested=tool_call.tool_name, tool_arguments=tool_call.arguments,
           tool_result=result, final_response=content, latency_ms=_latency(started),
           model=settings.gemini_model, execution_status="EXECUTED")
    db.commit()
    response = _chat_response(
        db, conversation, message,
        tool_calls=[{"tool_name": tool_call.tool_name, "status": "EXECUTED"}],
        lang="ar" if is_ar else "en",
        user_message=last_user_msg.content if last_user_msg else "",
        intent=f"confirm_{result.get('action') or tool_call.tool_name}",
    )
    response["appointment"] = appointment
    if result.get("action") == "CANCEL_ALL":
        response["cancelled_count"] = result.get("cancelled_count", 0)
    return response


# ---------------- helpers ----------------

def _latency(started: float) -> int:
    return int((time_module.monotonic() - started) * 1000)


def _jsonable(value: Any) -> Any:
    try:
        return json.loads(json.dumps(value, default=str))
    except Exception:  # noqa: BLE001
        return {}


def _safe_for_model(result: dict) -> dict:
    """Trim tool results before feeding them back into the model."""
    trimmed = _jsonable(result)
    if "available_slots" in trimmed and isinstance(trimmed["available_slots"], list):
        trimmed["available_slots"] = trimmed["available_slots"][:8]
    return trimmed


def _build_context(db: Session, conversation: AiConversation, hospital: Optional[Hospital],
                   page_context: Optional[dict] = None,
                   cross_hospital: bool = False) -> str:
    from app.services.catalog import list_departments
    departments = list_departments(db, conversation.hospital_id)
    lines = [f"ACTIVE HOSPITAL: {hospital.name}" if hospital else "HOSPITAL: unknown"]
    if hospital:
        lines.append(f"Address: {hospital.address or 'n/a'} | Phone: {hospital.phone or 'n/a'}")
        settings = hospital.settings or {}
        if settings.get("emergency_contact_phone"):
            lines.append(f"Emergency phone: {settings['emergency_contact_phone']}")
    if cross_hospital:
        network = (
            db.query(Hospital)
            .filter(Hospital.is_active.is_(True))
            .order_by(Hospital.name)
            .all()
        )
        if network:
            lines.append(
                "\nSERVICE NETWORK (patients may search and book at any of these "
                "active hospitals):"
            )
            for h in network:
                lines.append(f"- {h.name} | {h.city or 'Egypt'} | hospital_id: {h.id}")
            lines.append(
                "CROSS-HOSPITAL PATIENT MODE: The public doctor directory spans every "
                "hospital above. Use search_doctors (optionally with hospital_name) to "
                "resolve exact doctor UUIDs and always mention the hospital name. "
                "Policies, staff data, and internal operations remain scoped to the "
                "active hospital."
            )
    if page_context:
        # Trusted application data about where the user is and what they are
        # allowed to see — lets "this department" resolve without re-explaining.
        lines.append("USER CONTEXT (trusted application data):")
        if page_context.get("path"):
            lines.append(f"- Current page: {page_context['path']}")
        if page_context.get("role"):
            lines.append(f"- User role: {page_context['role']}")
        if page_context.get("department"):
            lines.append(f"- Selected department on page: {page_context['department']}")
    lines.append("DEPARTMENTS (only these exist):")
    for d in departments:
        lines.append(f"- {d['name']} ({d['code']})")
        if d.get("description"):
            lines.append(f"  {d['description']}")

    # Inject doctors so the assistant always knows real UUIDs. In cross-hospital
    # patient mode the network is larger, so the search tool is authoritative.
    from app.models.people import Doctor
    from app.models.identity import User
    if cross_hospital:
        lines.append(
            "\nDOCTOR SEARCH: Call search_doctors before naming or booking a doctor. "
            "Use the exact UUID returned by the tool; never invent IDs."
        )
    else:
        docs = (
            db.query(Doctor)
            .join(User, Doctor.user_id == User.id)
            .filter(
                Doctor.hospital_id == conversation.hospital_id,
                Doctor.deleted_at.is_(None),
                Doctor.is_active.is_(True),
            )
            .all()
        )
        if docs:
            lines.append("\nDOCTORS IN THIS HOSPITAL (use their exact id when calling create_booking_request or get_available_slots):")
            for doc in docs:
                dept_name = doc.department.name if doc.department else "General"
                lines.append(f"- Doctor: {doc.user.full_name} | Department: {dept_name} | id: {doc.id}")

    # Inject patient upcoming appointments so assistant always knows real IDs and dates
    patient = db.query(Patient).filter(Patient.user_id == conversation.user_id).first()
    if patient:
        from datetime import date
        from app.models.appointments import Appointment
        active_apps = (
            db.query(Appointment)
            .filter(
                Appointment.patient_id == patient.id,
                Appointment.status.in_(["BOOKED", "CONFIRMED", "ARRIVED", "WAITING"]),
                Appointment.appointment_date >= date.today(),
            )
            .order_by(Appointment.appointment_date.asc(), Appointment.start_time.asc())
            .limit(10)
            .all()
        )
        if active_apps:
            lines.append("\nPATIENT ACTIVE UPCOMING APPOINTMENTS:")
            for a in active_apps:
                doc = a.doctor.user.full_name if a.doctor and a.doctor.user else "Doctor"
                dept = a.doctor.department.name if a.doctor and a.doctor.department else "Clinic"
                cancellable = "YES (can be cancelled/rescheduled with cancel_appointment)" if a.status in ["BOOKED", "CONFIRMED"] else "NO (patient already arrived at clinic)"
                lines.append(
                    f"- appointment_id: {a.id} | Date: {a.appointment_date} {str(a.start_time)[:5]} | "
                    f"Doctor: {doc} ({dept}) | Status: {a.status} | Cancellable: {cancellable}"
                )

    # Inject doctor schedule and cancellations context if user is a doctor
    doc_self = (
        db.query(Doctor)
        .filter(
            Doctor.user_id == conversation.user_id,
            Doctor.hospital_id == conversation.hospital_id,
            Doctor.deleted_at.is_(None),
        )
        .first()
    )
    if not doc_self:
        doc_self = (
            db.query(Doctor)
            .filter(
                Doctor.user_id == conversation.user_id,
                Doctor.deleted_at.is_(None),
            )
            .first()
        )
    if doc_self:
        from datetime import date as dt_date, timedelta
        from app.models.appointments import Appointment
        today = dt_date.today()
        doc_appts = (
            db.query(Appointment)
            .filter(
                Appointment.doctor_id == doc_self.id,
                Appointment.appointment_date >= today - timedelta(days=7),
                Appointment.appointment_date <= today + timedelta(days=14),
            )
            .order_by(Appointment.appointment_date.asc(), Appointment.start_time.asc())
            .all()
        )
        dept_name = doc_self.department.name if doc_self.department else "General"
        lines.append(f"\nDOCTOR SCHEDULE CONTEXT (Logged in doctor: Dr. {doc_self.user.full_name}, Department: {dept_name}):")
        lines.append(f"- Doctor ID: {doc_self.id}")
        today_appts = [a for a in doc_appts if a.appointment_date == today]
        cancelled_appts = [a for a in doc_appts if a.status == "CANCELLED"]
        active_appts = [a for a in doc_appts if a.status in ["BOOKED", "CONFIRMED", "ARRIVED", "WAITING", "IN_CONSULTATION"]]
        lines.append(f"- Total in current window (past 7 to next 14 days): {len(doc_appts)}")
        lines.append(f"- Today's registered appointments: {len(today_appts)}")
        lines.append(f"- Active upcoming appointments: {len(active_appts)}")
        lines.append(f"- Cancelled appointments in schedule: {len(cancelled_appts)}")
        if cancelled_appts:
            lines.append("CANCELLED APPOINTMENTS IN YOUR SCHEDULE (Answer directly when doctor asks who cancelled):")
            for c in cancelled_appts:
                p_name = c.patient.user.full_name if c.patient and c.patient.user else "Patient"
                p_phone = c.patient.user.phone if c.patient and c.patient.user else ""
                lines.append(f"  * Date: {c.appointment_date} at {str(c.start_time)[:5]} | Patient: {p_name} ({p_phone}) | Status: CANCELLED (appointment_id: {c.id})")
        if today_appts:
            lines.append("TODAY'S REGISTERED PATIENTS:")
            for t_a in today_appts:
                p_name = t_a.patient.user.full_name if t_a.patient and t_a.patient.user else "Patient"
                lines.append(f"  * Time: {str(t_a.start_time)[:5]} | Patient: {p_name} | Status: {t_a.status} (appointment_id: {t_a.id})")
        if doc_appts:
            lines.append("UPCOMING SCHEDULE APPOINTMENTS:")
            for a in doc_appts:
                if a.appointment_date > today:
                    p_name = a.patient.user.full_name if a.patient and a.patient.user else "Patient"
                    lines.append(f"  * Date: {a.appointment_date} at {str(a.start_time)[:5]} | Patient: {p_name} | Status: {a.status} (appointment_id: {a.id})")
    return "\n".join(lines)


def _build_contents(db: Session, conversation: AiConversation, context_payload: str) -> List[dict]:
    contents = [{"role": "user", "parts": [{"text": f"[SYSTEM CONTEXT — trusted application data]\n{context_payload}"}]}]
    history = (
        db.query(AiMessage)
        .filter(AiMessage.conversation_id == conversation.id)
        .order_by(AiMessage.created_at.desc())
        .limit(16)
        .all()
    )
    for message in reversed(history):
        role = "user" if message.role == "user" else "model"
        contents.append({"role": role, "parts": [{"text": message.content}]})
    return contents


def _degraded_response(db: Session, conversation: AiConversation, started: float,
                       actor: Actor, error: Optional[str] = None, user_message: str = "",
                       lang: str = "en") -> dict:
    msg_lower = (user_message or "").lower()

    if lang == "ar":
        if any(k in msg_lower for k in ["بطن", "معدة", "تعبان", "وجع", "ألم", "مغص", "ترجيع", "استفراغ", "إسهال", "حموضة", "قولون", "stomach", "pain"]):
            content = (
                "سلامتك وألف لا بأس عليك. بالنسبة لألم البطن أو الجهاز الهضمي، يُنصح بالكشف لدى طبيب في قسم **الطب العام (General Medicine)** أو **الباطنة** لتقييم حالتك بدقة.\n\n"
                "يمكنك اختيار الطبيب وحجز موعد كشف مباشرة عبر قائمة **العيادات والمواعيد** بالتطبيق، أو التوجه للاستقبال بالمستشفى.\n\n"
                "⚠️ **تنبيه هام:** إذا كان الألم شديداً جداً أو مفاجئاً أو مصحوباً بنزيف، يرجى التوجه فوراً لقسم **الطوارئ** أو الاتصال برقم الإسعاف (123)."
            )
        elif any(k in msg_lower for k in ["عظام", "كسر", "مفصل", "ظهر", "ركبة", "فقرات", "bone"]):
            content = (
                "سلامتك وألف عافية. بالنسبة لآلام العظام أو المفاصل أو الظهر، العيادة الأنسب لك هي قسم **العظام (Orthopedics)**.\n\n"
                "يمكنك اختيار الطبيب وحجز الموعد المناسب فوراً عبر قائمة **العيادات** بالتطبيق."
            )
        elif any(k in msg_lower for k in ["طفل", "ابن", "بنت", "حرارة", "سخونية", "تطعيم", "child", "pediatric"]):
            content = (
                "ألف سلامة على البطل الصغير. يُرجى مراجعة قسم **طب الأطفال (Pediatrics)** لفحص الحالة وتقديم الرعاية الطبية المناسبة.\n\n"
                "يمكنك حجز الموعد فوراً من خلال صفحة العيادات بالتطبيق."
            )
        elif any(k in msg_lower for k in ["قلب", "صدر", "نهجان", "ضيق", "تنفس", "heart"]):
            content = (
                "سلامتك. إذا كنت تشعر بأي ألم في الصدر أو ضيق مفاجئ في التنفس، يُرجى التوجه فوراً إلى **قسم الطوارئ** بالمستشفى أو الاتصال بالإسعاف (123) دون تأخير.\n\n"
                "للحالات المستقرة، يمكنك حجز موعد في قسم **القلب والأوعية الدموية** عبر التطبيق."
            )
        elif any(k in msg_lower for k in ["حجز", "موعد", "كشف", "دكتور", "طبيب", "عيادة", "book", "appointment"]):
            content = (
                "أهلاً بك! يمكنك استعراض جميع الأطباء والعيادات المتاحة وحجز موعدك فوراً وبكل سهولة من خلال قسم **العيادات والمواعيد** في التطبيق."
            )
        else:
            content = (
                "أهلاً بك، نعتذر عن أي ضغط مؤقت في معالجة الذكاء الاصطناعي. "
                "يمكنك دائماً حجز مواعيدك، إلغاؤها، أو متابعة دورك في الانتظار مباشرةً عبر أقسام التطبيق، أو التوجه للاستقبال لمساعدتك فوراً.\n\n"
                "⚠️ لحالات الطوارئ، يرجى الاتصال بالإسعاف (123) أو التوجه لقسم الطوارئ فوراً."
            )
    else:
        if any(k in msg_lower for k in ["stomach", "pain", "abdominal", "nausea", "vomit", "diarrhea", "بطن", "معدة", "تعبان", "وجع", "ألم", "مغص"]):
            content = (
                "I'm sorry you're not feeling well. For abdominal or digestive discomfort, we recommend seeing a doctor in **General Medicine** or **Internal Medicine** for a proper evaluation.\n\n"
                "You can pick a doctor and book a visit directly from the **Clinics & Appointments** section, or head to the hospital reception.\n\n"
                "⚠️ **Important:** if the pain is severe, sudden, or accompanied by bleeding, please go to the **Emergency Department** immediately or call emergency services (123)."
            )
        elif any(k in msg_lower for k in ["bone", "fracture", "joint", "back", "knee", "spine", "عظام", "كسر", "مفصل", "ظهر", "ركبة"]):
            content = (
                "Get well soon. For bone, joint, or back pain, the right place is the **Orthopedics** department.\n\n"
                "You can choose a doctor and book a suitable appointment right away from the **Clinics** section."
            )
        elif any(k in msg_lower for k in ["child", "kid", "baby", "fever", "vaccine", "pediatric", "طفل", "ابن", "بنت", "حرارة", "تطعيم"]):
            content = (
                "Wishing your little one a quick recovery. Please visit the **Pediatrics** department for an examination and appropriate care.\n\n"
                "You can book an appointment right away from the Clinics page."
            )
        elif any(k in msg_lower for k in ["heart", "chest", "breath", "قلب", "صدر", "ضيق", "تنفس"]):
            content = (
                "Your safety comes first. If you feel any chest pain or sudden shortness of breath, please go to the **Emergency Department** immediately or call emergency services (123) without delay.\n\n"
                "For stable conditions, you can book an appointment with the **Cardiology** department through the app."
            )
        elif any(k in msg_lower for k in ["book", "appointment", "doctor", "clinic", "حجز", "موعد", "دكتور", "طبيب", "عيادة"]):
            content = (
                "Hello! You can browse all available doctors and clinics and book your appointment easily from the **Clinics & Appointments** section."
            )
        else:
            content = (
                "Hello — we apologize for a temporary delay in the AI service. "
                "You can always book or cancel appointments and follow your queue directly in the app, or visit the reception desk for immediate help.\n\n"
                "⚠️ For emergencies, please call emergency services (123) or go to the Emergency Department immediately."
            )

    message = AiMessage(conversation_id=conversation.id, role="assistant", content=content)
    db.add(message)
    conversation.last_message_at = datetime.now(timezone.utc)
    _audit(db, actor, conversation, safety=None, intent="degraded",
           final_response=content, latency_ms=_latency(started),
           model=get_settings().gemini_model, execution_status=f"DEGRADED{': ' + error if error else ''}")
    db.commit()
    return _chat_response(
        db, conversation, message, tool_calls=[], degraded=True, lang=lang,
        user_message=user_message, intent="degraded",
    )


def _generate_suggested_replies(
    message_content: str,
    pending_action: Optional[dict] = None,
    emergency: Optional[dict] = None,
    lang: str = "en",
    user_message: str = "",
    intent: Optional[str] = None,
) -> List[dict]:
    """Return follow-up chips that match the action/request, never a fixed list.

    The model writes the free-text answer; this function owns the safe, clickable
    next steps. Suggestions are intentionally deterministic so an action card's
    "confirm" chip can never say "confirm booking" while cancelling a booking.
    """
    is_ar = lang == "ar"

    def s(icon: str, ar_label: str, ar_text: str, en_label: str, en_text: str) -> dict:
        return {
            "icon": icon,
            "label": ar_label if is_ar else en_label,
            "text": ar_text if is_ar else en_text,
        }

    if emergency:
        return [
            s("🚑", "الاتصال بالإسعاف (123)", "أريد طلب الإسعاف فوراً لحالة طارئة",
              "Call an ambulance (123)", "I need an ambulance immediately, this is an emergency"),
            s("🏥", "طريق قسم الطوارئ", "أين يقع قسم الطوارئ بالمستشفى وكيف أصل إليه؟",
              "Emergency department route", "Where is the emergency department and how do I get there?"),
            s("📞", "رقم طوارئ المستشفى", "ما هو رقم هاتف الطوارئ المباشر بالمستشفى؟",
              "Hospital emergency line", "What is the hospital's direct emergency phone number?"),
        ]

    if pending_action:
        action = str(pending_action.get("action") or "").upper()
        summary = pending_action.get("summary") or {}
        count = summary.get("count") or pending_action.get("count") or 0
        doctor = summary.get("doctor_name") or ""
        when = " • ".join(
            str(value) for value in (summary.get("date"), summary.get("start_time")) if value
        )

        if action == "CANCEL_ALL":
            confirm_label_ar = (
                f"تأكيد إلغاء جميع المواعيد ({count})" if count
                else "تأكيد إلغاء جميع المواعيد"
            )
            return [
                s("✅", confirm_label_ar,
                  "نعم، أؤكد إلغاء جميع مواعيدي القادمة",
                  "Confirm cancelling all appointments",
                  "Yes, I confirm cancelling all my upcoming appointments"),
                s("🛟", "الإبقاء على مواعيدي", "لا، أبقِ جميع مواعيدي كما هي",
                  "Keep my appointments", "No, keep all my appointments as they are"),
                s("✂️", "إلغاء موعد واحد فقط", "أريد إلغاء موعد واحد فقط وليس كل المواعيد",
                  "Cancel just one", "I only want to cancel one appointment, not all of them"),
                s("☎️", "التواصل مع الاستقبال", "أريد التواصل مع الاستقبال لمراجعة الإلغاء",
                  "Contact reception", "I want to speak to reception before cancelling"),
            ]

        if action == "CANCEL":
            detail_ar = f" ({doctor} {when})" if doctor or when else ""
            return [
                s("✅", "تأكيد إلغاء الموعد", f"نعم، أؤكد إلغاء هذا الموعد{detail_ar}",
                  "Confirm cancellation", "Yes, I confirm cancelling this appointment"),
                s("🛟", "الإبقاء على الموعد", "لا، أبقِ الموعد كما هو",
                  "Keep the appointment", "No, keep the appointment as it is"),
                s("🕒", "تأجيل بدل الإلغاء", "أريد تأجيل الموعد بدلًا من إلغائه",
                  "Reschedule instead", "I'd like to reschedule instead of cancelling"),
                s("☎️", "التواصل مع الاستقبال", "أريد التواصل مع الاستقبال بخصوص هذا الموعد",
                  "Contact reception", "I want to speak to reception about this appointment"),
            ]

        if action == "RESCHEDULE":
            return [
                s("✅", "تأكيد الموعد الجديد", "نعم، أؤكد الموعد الجديد",
                  "Confirm new time", "Yes, I confirm the new appointment time"),
                s("🕒", "اختيار وقت آخر", "أريد اختيار وقت آخر للموعد",
                  "Pick another time", "I'd like to choose a different time"),
                s("🛟", "الإبقاء على الموعد الحالي", "لا، أبقِ الموعد الحالي كما هو",
                  "Keep current time", "No, keep my current appointment time"),
                s("📋", "سياسة التعديل", "ما هي سياسة تعديل المواعيد؟",
                  "Change policy", "What is the appointment change policy?"),
            ]

        if action == "CHECK_IN":
            return [
                s("✅", "تأكيد تسجيل الحضور", "نعم، أؤكد تسجيل حضوري",
                  "Confirm check-in", "Yes, I confirm my check-in"),
                s("🛟", "الاحتفاظ بالموعد", "لا، أبقِ الموعد دون تسجيل حضور",
                  "Keep without check-in", "No, keep the appointment without checking in"),
                s("🎫", "كيف أفعّل تذكرة الدور؟", "كيف أفعّل تذكرة الدور بعد تسجيل الحضور؟",
                  "Activate my ticket", "How do I activate my queue ticket after check-in?"),
                s("☎️", "التواصل مع الاستقبال", "أريد التواصل مع الاستقبال قبل تسجيل الحضور",
                  "Contact reception", "I want to speak to reception before checking in"),
            ]

        # BOOK is the default pending mutating action.
        return [
            s("✅", "تأكيد الحجز الآن", "نعم، أؤكد حجز هذا الموعد",
              "Confirm booking now", "Yes, I confirm this booking"),
            s("🕒", "اختيار وقت آخر", "أريد اختيار وقت آخر قبل التأكيد",
              "Pick another time", "I'd like to choose another time before confirming"),
            s("❌", "إلغاء الطلب", "ألغِ طلب الحجز",
              "Cancel the request", "Cancel this booking request"),
            s("📋", "الأوراق المطلوبة", "ما هي الأوراق والتعليمات المطلوبة عند الحضور؟",
              "Required documents", "What documents and instructions do I need when I arrive?"),
        ]

    haystack = _normalized(f"{user_message} {message_content}")
    intent_value = _normalized(intent or "")

    # Completed confirmations have their own next steps.
    if intent_value.startswith("confirm_cancel"):
        return [
            s("🩺", "حجز موعد جديد", "أريد حجز موعد جديد",
              "Book a new visit", "I'd like to book a new appointment"),
            s("📅", "عرض مواعيدي", "أريد عرض مواعيدي الحالية",
              "View my appointments", "Show me my current appointments"),
            s("🕒", "تأجيل موعد آخر", "أريد تأجيل موعد آخر بدلًا من إلغائه",
              "Reschedule another", "I'd like to reschedule another appointment"),
            s("☎️", "التواصل مع الاستقبال", "أريد التواصل مع الاستقبال",
              "Contact reception", "I want to contact reception"),
        ]
    if intent_value.startswith("confirm_reschedule"):
        return [
            s("📄", "عرض الموعد الجديد", "أريد مراجعة تفاصيل الموعد الجديد",
              "View new appointment", "Show me the new appointment details"),
            s("📍", "إرشادات الوصول", "كيف أصل إلى العيادة في الموعد الجديد؟",
              "Getting there", "How do I reach the clinic for the new appointment?"),
            s("🕒", "تغيير الموعد مرة أخرى", "أريد تغيير الموعد مرة أخرى",
              "Change again", "I'd like to change the appointment again"),
            s("📋", "الأوراق المطلوبة", "ما الأوراق المطلوبة عند الحضور؟",
              "Required documents", "What documents do I need when I arrive?"),
        ]
    if intent_value.startswith("confirm_book"):
        return [
            s("📄", "عرض تفاصيل الموعد", "أريد مراجعة تفاصيل الموعد المحجوز",
              "View appointment", "Show me the full booked appointment details"),
            s("🎫", "تفعيل تذكرة الدور", "كيف أفعّل تذكرة الدور عند وصولي؟",
              "Activate ticket", "How do I activate my queue ticket when I arrive?"),
            s("🕒", "تغيير الموعد", "أريد تغيير موعد هذا الحجز",
              "Change booking", "I'd like to change this booking time"),
            s("👨‍👩‍👧", "حجز لمريض آخر", "أريد حجز موعد لمريض آخر من العائلة",
              "Book for a relative", "I'd like to book for another family member"),
        ]
    if intent_value.startswith("rejected_"):
        return [
            s("🩺", "حجز موعد", "أريد حجز موعد جديد",
              "Book a visit", "I'd like to book a new appointment"),
            s("📅", "عرض مواعيدي", "أريد عرض مواعيدي الحالية",
              "My appointments", "Show me my current appointments"),
            s("⏱️", "حالة الطابور", "ما حالة قائمة الانتظار الآن؟",
              "Queue status", "What is the current queue status?"),
            s("🙏", "شكراً، هذا كافٍ", "شكراً، هذا كل ما أحتاجه",
              "Thanks, that's all", "Thank you, that's all I needed"),
        ]

    # Tool intent is the strongest signal, then the user's own wording.
    if intent_value in {
        "cancel_appointment", "cancel_all_appointments",
    }:
        return [
            s("❌", "إلغاء أقرب موعد", "أريد إلغاء أقرب موعد قادم",
              "Cancel nearest", "I want to cancel my nearest upcoming appointment"),
            s("🕒", "تأجيل بدل الإلغاء", "أريد تأجيل الموعد بدلًا من إلغائه",
              "Reschedule instead", "I'd like to reschedule instead of cancelling"),
            s("📅", "عرض مواعيدي", "أريد عرض مواعيدي القادمة أولاً",
              "View appointments", "Show me my upcoming appointments first"),
            s("📋", "سياسة الإلغاء", "ما هي سياسة إلغاء المواعيد؟",
              "Cancellation policy", "What is the appointment cancellation policy?"),
        ]
    if intent_value in {"reschedule_appointment"}:
        return [
            s("🌅", "موعد صباحي", "أفضل موعداً في الفترة الصباحية",
              "Morning slot", "I'd prefer a morning appointment"),
            s("🌆", "موعد مسائي", "أفضل موعداً في الفترة المسائية",
              "Evening slot", "I'd prefer an evening appointment"),
            s("⚡", "أقرب موعد", "أريد أقرب موعد متاح",
              "Earliest slot", "I want the earliest available appointment"),
            s("🛟", "الإبقاء على الموعد", "لا، أبقِ الموعد الحالي كما هو",
              "Keep current", "No, keep my current appointment"),
        ]
    if intent_value in {
        "get_available_slots", "search_doctors", "create_booking_request",
    }:
        return [
            s("⚡", "أقرب موعد متاح", "أريد أقرب موعد متاح اليوم أو غداً",
              "Earliest available", "I want the earliest available slot today or tomorrow"),
            s("🌅", "مواعيد صباحية", "أفضل موعداً في الفترة الصباحية",
              "Morning slots", "I'd prefer a morning appointment"),
            s("💵", "رسوم الكشف والتأمين", "ما هي رسوم الكشف وهل يشمل التأمين؟",
              "Fees & insurance", "What are the fees and is insurance accepted?"),
            s("📋", "الأوراق المطلوبة", "ما الأوراق المطلوبة عند الحضور؟",
              "Required documents", "What documents do I need when I arrive?"),
        ]
    if intent_value in {
        "get_queue_status", "get_my_queue_status", "check_in", "get_queue_ticket",
    }:
        return [
            s("⏱️", "حالة دوري الآن", "ما حالة دوري الحالية وكم أمامي؟",
              "My queue status", "What is my current queue position and how many are ahead?"),
            s("🎫", "تفعيل دوري بالـ QR", "كيف أفعّل دوري المحجوز بمسح رمز QR؟",
              "Activate with QR", "How do I activate my reserved turn with the QR pass?"),
            s("🔔", "تنبيه عند اقتراب دوري", "كيف يتم تنبيهي عند اقتراب دوري؟",
              "Notify near turn", "How will I be notified when my turn is near?"),
            s("🩺", "حجز يوم آخر", "أريد حجز موعد في يوم آخر لتفادي الانتظار",
              "Book another day", "I'd like to book another day to avoid waiting"),
        ]
    if intent_value in {"get_patient_appointments"}:
        return [
            s("❌", "إلغاء موعد", "أريد إلغاء أحد مواعيدي",
              "Cancel one", "I want to cancel one of my appointments"),
            s("🕒", "تأجيل موعد", "أريد تأجيل أحد مواعيدي",
              "Reschedule one", "I want to reschedule one of my appointments"),
            s("📄", "تفاصيل موعد", "أريد مراجعة تفاصيل موعد معين",
              "Appointment details", "Show me the details of a specific appointment"),
            s("📋", "الأوراق المطلوبة", "ما الأوراق المطلوبة قبل الحضور؟",
              "Required documents", "What documents do I need before arriving?"),
        ]
    if intent_value in {"get_hospital_policies"}:
        return [
            s("💳", "شركات التأمين", "ما شركات التأمين الطبي المعتمدة؟",
              "Accepted insurers", "Which insurance companies are accepted?"),
            s("🧪", "شروط الصيام", "هل يحتاج هذا الفحص إلى صيام؟",
              "Fasting rules", "Does this test require fasting?"),
            s("📍", "مكان الاستقبال", "أين أتوجه لفتح الملف عند وصولي؟",
              "Reception desk", "Where do I go to open my file when I arrive?"),
            s("🕒", "مواعيد الاستقبال", "ما مواعيد عمل الاستقبال؟",
              "Reception hours", "What are the reception working hours?"),
        ]

    # Natural-language categories. Cancel/reschedule/queue are checked before
    # booking so "ألغِ موعدي" never gets booking-only chips.
    if any(k in haystack for k in ["الغاء", "الغ", "cancel", "الغي"]):
        return [
            s("❌", "إلغاء أقرب موعد", "أريد إلغاء أقرب موعد قادم",
              "Cancel nearest", "I want to cancel my nearest upcoming appointment"),
            s("🕒", "تأجيل بدل الإلغاء", "أريد تأجيل الموعد بدلًا من إلغائه",
              "Reschedule instead", "I'd like to reschedule instead of cancelling"),
            s("📅", "عرض مواعيدي", "أريد عرض مواعيدي القادمة أولاً",
              "View appointments", "Show me my upcoming appointments first"),
            s("📋", "سياسة الإلغاء", "ما هي سياسة إلغاء المواعيد؟",
              "Cancellation policy", "What is the appointment cancellation policy?"),
        ]
    if any(k in haystack for k in ["تاجيل", "تغيير الموعد", "reschedule", "move my appointment"]):
        return [
            s("🌅", "موعد صباحي", "أفضل موعداً في الفترة الصباحية",
              "Morning slot", "I'd prefer a morning appointment"),
            s("🌆", "موعد مسائي", "أفضل موعداً في الفترة المسائية",
              "Evening slot", "I'd prefer an evening appointment"),
            s("⚡", "أقرب موعد", "أريد أقرب موعد متاح",
              "Earliest slot", "I want the earliest available appointment"),
            s("🛟", "الإبقاء على الموعد", "لا، أبقِ الموعد الحالي كما هو",
              "Keep current", "No, keep my current appointment"),
        ]
    if any(k in haystack for k in ["طابور", "دور", "انتظار", "تذكره", "queue", "wait", "turn", "ticket"]):
        return [
            s("⏱️", "حالة دوري الآن", "ما حالة دوري الحالية وكم أمامي؟",
              "My queue status", "What is my current queue position and how many are ahead?"),
            s("🎫", "تفعيل دوري بالـ QR", "كيف أفعّل دوري المحجوز بمسح رمز QR؟",
              "Activate with QR", "How do I activate my reserved turn with the QR pass?"),
            s("🔔", "تنبيه عند اقتراب دوري", "كيف يتم تنبيهي عند اقتراب دوري؟",
              "Notify near turn", "How will I be notified when my turn is near?"),
            s("🩺", "حجز يوم آخر", "أريد حجز موعد في يوم آخر لتفادي الانتظار",
              "Book another day", "I'd like to book another day to avoid waiting"),
        ]
    # \"الم\" is also a prefix in common words such as \"المطلوبة\", so require
    # it to stand alone (ألم / pain) instead of matching any substring.
    has_symptom = bool(
        re.search(r"(?<![\u0600-\u06FF])الم(?![\u0600-\u06FF])", haystack)
    ) or any(k in haystack for k in [
        "وجع", "صداع", "دوخه", "سخونيه", "حراره", "مغص", "بطن",
        "صدر", "تنفس", "كحه", "تعبان", "مفصل", "ركبه", "ظهر", "اسهال",
        "قيء", "غثيان", "حساسيه", "طفح", "pain", "headache", "dizzy",
        "fever", "cough", "nausea", "rash", "symptom", "sick",
    ])
    if has_symptom:
        return [
            s("🩺", "حجز مع العيادة المناسبة", "أريد حجز موعد في العيادة المناسبة لحالتي",
              "Book the right clinic", "I'd like to book the right clinic for my symptoms"),
            s("⚡", "أقرب موعد متاح", "ما أقرب موعد متاح في هذه العيادة؟",
              "Earliest appointment", "What is the earliest available appointment in this clinic?"),
            s("📋", "الأوراق المطلوبة", "ما الأوراق والتعليمات المطلوبة قبل الزيارة؟",
              "What to bring", "What documents and instructions do I need before the visit?"),
            s("🚨", "متى أتوجه للطوارئ؟", "ما الأعراض التي تستدعي التوجه للطوارئ فوراً؟",
              "When is it an emergency?", "Which symptoms require going to the emergency department immediately?"),
        ]
    if any(k in haystack for k in [
        "ورق", "مستند", "تامين", "صيام", "تحليل", "اشعه", "زياره", "سياسه",
        "policy", "document", "insurance", "fasting", "test", "visit",
    ]):
        return [
            s("💳", "شركات التأمين", "ما شركات التأمين الطبي المعتمدة؟",
              "Accepted insurers", "Which insurance companies are accepted?"),
            s("🧪", "شروط الصيام", "هل يحتاج هذا الفحص إلى صيام؟",
              "Fasting rules", "Does this test require fasting?"),
            s("📍", "مكان الاستقبال", "أين أتوجه لفتح الملف عند وصولي؟",
              "Reception desk", "Where do I go to open my file when I arrive?"),
            s("🕒", "مواعيد الاستقبال", "ما مواعيد عمل الاستقبال؟",
              "Reception hours", "What are the reception working hours?"),
        ]
    if any(k in haystack for k in ["شكرا", "شكراً", "thanks", "thank you"]) and len(haystack) < 90:
        return [
            s("🏠", "العودة للرئيسية", "أريد العودة إلى الصفحة الرئيسية",
              "Back to home", "Take me back to the home page"),
            s("📅", "عرض مواعيدي", "أريد عرض مواعيدي",
              "My appointments", "Show me my appointments"),
            s("🩺", "حجز موعد جديد", "أريد حجز موعد جديد",
              "Book a new visit", "I'd like to book a new appointment"),
            s("⏱️", "حالة الطابور", "ما حالة قائمة الانتظار الآن؟",
              "Queue status", "What is the current queue status?"),
        ]
    if any(k in haystack for k in [
        "حجز", "موعد", "احجز", "كشف", "عياده", "دكتور", "طبيب", "book",
        "appointment", "doctor", "clinic", "specialty",
    ]):
        return [
            s("⚡", "أقرب موعد متاح", "أريد أقرب موعد متاح اليوم أو غداً",
              "Earliest available", "I want the earliest available slot today or tomorrow"),
            s("🌅", "مواعيد صباحية", "أفضل موعداً في الفترة الصباحية",
              "Morning slots", "I'd prefer a morning appointment"),
            s("💵", "رسوم الكشف والتأمين", "ما هي رسوم الكشف وهل يشمل التأمين؟",
              "Fees & insurance", "What are the fees and is insurance accepted?"),
            s("📋", "الأوراق المطلوبة", "ما الأوراق المطلوبة عند الحضور؟",
              "Required documents", "What documents do I need when I arrive?"),
        ]

    return [
        s("🩺", "حجز موعد في عيادة", "أريد حجز موعد في العيادات لأقرب وقت متاح",
          "Book a clinic visit", "I'd like to book a clinic appointment at the earliest available time"),
        s("⏱️", "الاستعلام عن قائمة الانتظار", "ما هي حالة قائمة الانتظار الحالية في العيادات؟",
          "Check the queue", "What is the current waiting list status?"),
        s("📋", "الأوراق والتعليمات", "ما الأوراق والتعليمات المطلوبة عند الحضور؟",
          "Documents & instructions", "What documents and instructions do I need when I arrive?"),
        s("☎️", "التواصل مع الاستقبال", "أريد التواصل مع الاستقبال لسؤال آخر",
          "Contact reception", "I'd like to contact reception with another question"),
    ]


def _chat_response(db: Session, conversation: AiConversation, message: AiMessage,
                   tool_calls: List[dict], degraded: bool = False, citations=None,
                   pending_action=None, emergency=None, lang: str = "en",
                   user_message: str = "", intent: Optional[str] = None) -> dict:
    suggested = _generate_suggested_replies(
        message.content, pending_action=pending_action, emergency=emergency,
        lang=lang, user_message=user_message, intent=intent,
    )
    return {
        "conversation_id": str(conversation.id),
        "message": {
            "id": str(message.id), "role": "assistant", "content": message.content,
            "safety_flag": message.safety_flag, "created_at": message.created_at.isoformat(),
        },
        "tool_calls": tool_calls,
        "citations": citations,
        "pending_action": pending_action,
        "emergency": emergency,
        "degraded": degraded,
        "suggested_replies": suggested,
    }


def _audit(db: Session, actor: Actor, conversation: AiConversation, *, safety,
           intent: Optional[str], final_response: Optional[str], latency_ms: int,
           model: str, execution_status: str, tool_requested: Optional[str] = None,
           tool_arguments: Optional[dict] = None, tool_result: Optional[dict] = None) -> None:
    retrieved = None
    if tool_result and isinstance(tool_result, dict) and "results" in tool_result:
        retrieved = [
            {"filename": r.get("filename"), "page": r.get("page_number"),
             "injection_flagged": r.get("injection_flagged", False)}
            for r in tool_result["results"][:5]
        ]
    db.add(AiAuditLog(
        user_id=actor.user_id, hospital_id=conversation.hospital_id,
        conversation_id=conversation.id, intent=intent,
        safety_result=(("EMERGENCY" if safety.is_emergency else "CLEAN") if safety else None),
        retrieved_documents=retrieved, tool_requested=tool_requested,
        tool_arguments=_jsonable(tool_arguments) if tool_arguments else None,
        tool_result=_jsonable(tool_result) if tool_result else None,
        final_response=final_response, model=model,
        execution_status=execution_status, latency_ms=latency_ms,
    ))
