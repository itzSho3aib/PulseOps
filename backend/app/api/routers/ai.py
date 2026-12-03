import uuid
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, Response

from app.ai import agent as agent_module
from app.ai.gemini_client import get_gemini_client
from app.api import deps
from app.auth.dependencies import Actor, get_current_actor
from app.core.exceptions import AppError, NotFoundError, PermissionDeniedError
from app.core.responses import ok
from app.models.ai import AiConversation, AiMessage, AiToolCall
from app.models.enums import RoleEnum
from app.schemas.ai import ChatRequest, ConversationCreate, SpeakRequest
from app.services.serializers import ai_message_out, conversation_out

router = APIRouter(prefix="/ai", tags=["ai"])


def _resolve_hospital(db, actor: Actor, requested: str | None) -> uuid.UUID:
    from app.ai.agent import _resolve_hospital_id
    return _resolve_hospital_id(db, actor, uuid.UUID(requested) if requested else None)


@router.post("/conversations", status_code=201)
def create_conversation(payload: ConversationCreate, db=Depends(deps.db_session),
                        actor: Actor = Depends(get_current_actor)):
    actor.require("ai:use")
    hospital_id = _resolve_hospital(db, actor, payload.hospital_id)
    conversation = agent_module.get_or_create_conversation(db, actor, hospital_id, None)
    db.commit()
    return ok(conversation_out(conversation))


@router.get("/conversations")
def list_conversations(db=Depends(deps.db_session), actor: Actor = Depends(get_current_actor)):
    actor.require("ai:use")
    rows = (
        db.query(AiConversation)
        .filter(AiConversation.user_id == actor.user_id)
        .order_by(AiConversation.last_message_at.desc().nullslast(), AiConversation.created_at.desc())
        .limit(50).all()
    )
    return ok([conversation_out(c) for c in rows])


@router.get("/conversations/{conversation_id}/messages")
def conversation_messages(conversation_id: uuid.UUID, db=Depends(deps.db_session),
                          actor: Actor = Depends(get_current_actor)):
    actor.require("ai:use")
    messages = agent_module.conversation_messages(db, actor, conversation_id)
    return ok([ai_message_out(m) for m in messages])


@router.delete("/conversations/{conversation_id}")
def delete_conversation(conversation_id: uuid.UUID, db=Depends(deps.db_session),
                        actor: Actor = Depends(get_current_actor)):
    actor.require("ai:use")
    conversation = db.get(AiConversation, conversation_id)
    if conversation is None:
        raise NotFoundError("Conversation not found.")
    if conversation.user_id != actor.user_id:
        raise PermissionDeniedError("This conversation belongs to another user.")
    
    db.query(AiMessage).filter(AiMessage.conversation_id == conversation_id).delete(synchronize_session=False)
    db.query(AiToolCall).filter(AiToolCall.conversation_id == conversation_id).delete(synchronize_session=False)
    db.delete(conversation)
    db.commit()
    return ok({"deleted": True, "conversation_id": str(conversation_id)})


@router.delete("/conversations")
def delete_all_conversations(db=Depends(deps.db_session), actor: Actor = Depends(get_current_actor)):
    actor.require("ai:use")
    conv_ids = [c.id for c in db.query(AiConversation.id).filter(AiConversation.user_id == actor.user_id).all()]
    if conv_ids:
        db.query(AiMessage).filter(AiMessage.conversation_id.in_(conv_ids)).delete(synchronize_session=False)
        db.query(AiToolCall).filter(AiToolCall.conversation_id.in_(conv_ids)).delete(synchronize_session=False)
        db.query(AiConversation).filter(AiConversation.id.in_(conv_ids)).delete(synchronize_session=False)
        db.commit()
    return ok({"deleted": True, "count": len(conv_ids)})


@router.post("/chat")
def chat(payload: ChatRequest, db=Depends(deps.db_session),
         actor: Actor = Depends(get_current_actor),
         _rl=Depends(deps.rate_limit_ai)):
    actor.require("ai:use")
    conversation = db.get(AiConversation, uuid.UUID(payload.conversation_id))
    if conversation is None:
        raise NotFoundError("Conversation not found.")
    if conversation.user_id != actor.user_id:
        raise PermissionDeniedError("This conversation belongs to another user.")
    result = agent_module.handle_chat(db, actor, conversation, payload.message,
                                      page_context=payload.page_context)
    return ok(result)


@router.post("/tts")
def text_to_speech(payload: SpeakRequest, actor: Actor = Depends(get_current_actor),
                   _rl=Depends(deps.rate_limit_ai)):
    """Spoken version of an assistant reply (Gemini TTS). Returns audio/wav."""
    actor.require("ai:use")
    audio = get_gemini_client().synthesize_speech(payload.text)
    return Response(content=audio, media_type="audio/wav")


@router.post("/chat/stream")
async def chat_stream(payload: ChatRequest, db=Depends(deps.db_session),
                      actor: Actor = Depends(get_current_actor),
                      _rl=Depends(deps.rate_limit_ai)):
    """SSE streaming chat. Events:
      event: status  — {tool_name, phase: start|end, status?}
      event: delta   — {text} streamed answer tokens (final round only)
      event: done    — full chat response payload (same shape as POST /ai/chat)
      event: error   — {message} user-safe error text
    """
    import asyncio
    import json as _json
    import queue as _queue

    from fastapi.responses import StreamingResponse

    actor.require("ai:use")
    conversation = db.get(AiConversation, uuid.UUID(payload.conversation_id))
    if conversation is None:
        raise NotFoundError("Conversation not found.")
    if conversation.user_id != actor.user_id:
        raise PermissionDeniedError("This conversation belongs to another user.")
    conversation_id = conversation.id

    events: _queue.Queue = _queue.Queue()
    SENTINEL = object()

    def _worker() -> None:
        try:
            def on_event(kind: str, data: dict) -> None:
                events.put((kind, data))

            result = agent_module.handle_chat(
                db, actor, conversation, payload.message,
                on_event=on_event, page_context=payload.page_context,
            )
            events.put(("done", result))
        except AppError as e:
            events.put(("error", {"message": e.message}))
        except Exception:
            import logging
            logging.getLogger("pulseops.ai").exception("Streaming chat failed")
            events.put(("error", {"message": "The assistant is temporarily unavailable. Please try again shortly."}))
        finally:
            events.put(SENTINEL)

    loop = asyncio.get_running_loop()

    async def _event_stream():
        # The agent is synchronous (threadpool DB + httpx) — run it in a worker
        # thread and pump progress events into this async generator.
        task = loop.run_in_executor(None, _worker)

        def _sse(kind: str, data) -> bytes:
            return f"event: {kind}\ndata: {_json.dumps(data, default=str, ensure_ascii=False)}\n\n".encode()

        yield _sse("start", {"conversation_id": str(conversation_id)})
        while True:
            item = await loop.run_in_executor(None, events.get)
            if item is SENTINEL:
                break
            kind, data = item
            yield _sse(kind, data)
        await task

    return StreamingResponse(
        _event_stream(),
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "Connection": "keep-alive",
            "X-Accel-Buffering": "no",
        },
    )


@router.post("/actions/{action_id}/confirm")
def confirm_action(action_id: uuid.UUID, db=Depends(deps.db_session),
                   actor: Actor = Depends(get_current_actor)):
    actor.require("ai:use")
    from app.models.ai import AiToolCall
    from app.models.enums import ToolCallStatus
    tool_call = db.get(AiToolCall, action_id)
    if tool_call is None:
        raise NotFoundError("Action not found.")
    if tool_call.user_id != actor.user_id:
        raise PermissionDeniedError("This action belongs to another user.")
    if tool_call.status != ToolCallStatus.PENDING_CONFIRMATION.value:
        raise AppError(f"Action is {tool_call.status}.", code="VALIDATION_ERROR")
    if tool_call.expires_at and tool_call.expires_at < datetime.now(timezone.utc):
        raise AppError("This action has expired. Please ask the assistant again.", code="VALIDATION_ERROR")
    conversation = db.get(AiConversation, tool_call.conversation_id)
    result = agent_module.handle_confirmation(db, actor, conversation)
    return ok(result)


@router.post("/actions/{action_id}/cancel")
def cancel_action(action_id: uuid.UUID, db=Depends(deps.db_session),
                  actor: Actor = Depends(get_current_actor)):
    actor.require("ai:use")
    from app.models.ai import AiToolCall
    from app.models.enums import ToolCallStatus
    tool_call = db.get(AiToolCall, action_id)
    if tool_call is None:
        raise NotFoundError("Action not found.")
    if tool_call.user_id != actor.user_id:
        raise PermissionDeniedError("This action belongs to another user.")
    tool_call.status = ToolCallStatus.REJECTED.value
    db.commit()
    return ok({"cancelled": True})
