from app.ai.agent import (
    _generate_suggested_replies,
    _looks_like_confirmation,
    _looks_like_pending_rejection,
)


def _labels(replies):
    return [item["label"] for item in replies]


def test_pending_cancellation_never_suggests_confirming_a_booking():
    replies = _generate_suggested_replies(
        "تم تحضير طلب إلغاء الموعد بنجاح.",
        pending_action={
            "action": "CANCEL",
            "summary": {
                "doctor_name": "Dr. Heba",
                "department_name": "Internal Medicine",
                "date": "2026-10-22",
                "start_time": "09:30",
            },
        },
        lang="ar",
    )
    labels = _labels(replies)
    assert any("تأكيد إلغاء" in label for label in labels)
    assert all("تأكيد الحجز" not in label for label in labels)


def test_pending_booking_has_booking_specific_confirmation():
    replies = _generate_suggested_replies(
        "تم تحضير طلب حجز الموعد بنجاح.",
        pending_action={
            "action": "BOOK",
            "summary": {
                "doctor_name": "Dr. Heba",
                "date": "2026-10-22",
                "start_time": "09:30",
            },
        },
        lang="ar",
    )
    labels = _labels(replies)
    assert any("تأكيد الحجز" in label for label in labels)
    assert all("تأكيد إلغاء" not in label for label in labels)


def test_booking_and_cancellation_requests_get_different_suggestions():
    booking = _generate_suggested_replies(
        "يرجى تأكيد الحجز.",
        lang="ar",
        user_message="أريد حجز موعد مع دكتورة هبة",
        intent="create_booking_request",
    )
    cancellation = _generate_suggested_replies(
        "تم العثور على موعدك.",
        lang="ar",
        user_message="أريد إلغاء موعدي",
        intent="get_patient_appointments",
    )
    assert _labels(booking) != _labels(cancellation)
    assert any("أقرب موعد" in label for label in _labels(booking))
    assert any("إلغاء" in label for label in _labels(cancellation))


def test_symptom_and_policy_requests_are_distinct():
    symptom = _generate_suggested_replies(
        "تحتاج تقييمًا طبيًا.",
        lang="ar",
        user_message="عندي صداع ودوخة",
    )
    policy = _generate_suggested_replies(
        "هذه سياسة الزيارة.",
        lang="ar",
        user_message="ما الأوراق المطلوبة والتأمين؟",
    )
    assert _labels(symptom) != _labels(policy)
    assert any("العيادة المناسبة" in label for label in _labels(symptom))
    assert any("التأمين" in label for label in _labels(policy))


def test_confirmation_and_rejection_phrases():
    assert _looks_like_confirmation("نعم، أؤكد إلغاء هذا الموعد")
    assert _looks_like_confirmation("Confirm booking now")
    assert _looks_like_confirmation("تمام")
    assert not _looks_like_confirmation("أريد حجز موعد")
    assert not _looks_like_confirmation("تم حجز الموعد مسبقًا")

    assert _looks_like_pending_rejection("لا، أبقِ الموعد كما هو")
    assert _looks_like_pending_rejection("إلغاء الطلب")
    assert _looks_like_pending_rejection("not now")
    assert not _looks_like_pending_rejection("أريد إلغاء الموعد")
