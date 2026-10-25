import uuid
from datetime import date
from unittest.mock import MagicMock

import pytest

from app.ai import tools
from app.auth.dependencies import Actor


class TestAiDoctorTools:
    def test_tools_registered(self):
        tool_names = [t["name"] for t in tools.TOOL_SCHEMAS]
        assert "get_doctor_appointments" in tool_names
        assert "get_doctor_queue" in tool_names
        assert "get_doctor_appointments" in tools.READ_TOOLS
        assert "get_doctor_queue" in tools.READ_TOOLS
        assert "get_doctor_appointments" in tools.READ_TOOL_FUNCTIONS
        assert "get_doctor_queue" in tools.READ_TOOL_FUNCTIONS

    def test_doctor_appointments_tool_query(self):
        db = MagicMock()
        actor = Actor(
            user_id=uuid.uuid4(),
            email="doctor.ahmed@pulseops.dev",
            hospital_id=uuid.uuid4(),
            hospital_role="DOCTOR",
        )
        ctx = tools.ToolContext(db=db, actor=actor, hospital_id=actor.hospital_id, conversation_id=uuid.uuid4())

        # Mock Doctor
        mock_doc = MagicMock()
        mock_doc.id = uuid.uuid4()
        mock_doc.user.full_name = "Dr. Ahmed Hassan"
        mock_doc.department.name = "Cardiology"

        # Mock Appointment query
        mock_appt = MagicMock()
        mock_appt.id = uuid.uuid4()
        mock_appt.patient.user.full_name = "Sara Ahmed"
        mock_appt.patient.user.phone = "+201011111111"
        mock_appt.appointment_date = date(2026, 10, 9)
        mock_appt.start_time = "10:00:00"
        mock_appt.end_time = "10:30:00"
        mock_appt.status = "CANCELLED"

        doc_query = MagicMock()
        doc_query.filter.return_value = doc_query
        doc_query.first.return_value = mock_doc

        appt_query = MagicMock()
        appt_query.filter.return_value = appt_query
        appt_query.order_by.return_value = appt_query
        appt_query.limit.return_value = appt_query
        appt_query.all.return_value = [mock_appt]

        def query_side_effect(model):
            if model == tools.Doctor:
                return doc_query
            if model == tools.Appointment:
                return appt_query
            return MagicMock()

        db.query.side_effect = query_side_effect

        res = tools.get_doctor_appointments(ctx, status="CANCELLED")
        assert res["cancelled_count"] == 1
        assert res["appointments"][0]["patient_name"] == "Sara Ahmed"
        assert res["appointments"][0]["is_cancelled"] is True

    def test_doctor_queue_tool(self):
        db = MagicMock()
        actor = Actor(
            user_id=uuid.uuid4(),
            email="doctor.ahmed@pulseops.dev",
            hospital_id=uuid.uuid4(),
            hospital_role="DOCTOR",
        )
        ctx = tools.ToolContext(db=db, actor=actor, hospital_id=actor.hospital_id, conversation_id=uuid.uuid4())

        mock_doc = MagicMock()
        mock_doc.id = uuid.uuid4()
        mock_doc.department_id = uuid.uuid4()
        mock_doc.user.full_name = "Dr. Ahmed Hassan"
        mock_doc.department.name = "Cardiology"

        mock_entry = MagicMock()
        mock_entry.ticket_number = "A-12"
        mock_entry.position = 1
        mock_entry.status = "WAITING"
        mock_entry.patient.user.full_name = "Sara Ahmed"
        mock_entry.patient.user.phone = "+201011111111"
        mock_entry.estimated_wait_minutes = 15
        mock_entry.arrival_time = None

        doc_query = MagicMock()
        doc_query.filter.return_value = doc_query
        doc_query.first.return_value = mock_doc

        queue_query = MagicMock()
        queue_query.join.return_value = queue_query
        queue_query.filter.return_value = queue_query
        queue_query.order_by.return_value = queue_query
        queue_query.all.return_value = [mock_entry]

        from app.models.queue import QueueEntry
        def query_side_effect(model):
            if model == tools.Doctor:
                return doc_query
            if model == QueueEntry:
                return queue_query
            return MagicMock()

        db.query.side_effect = query_side_effect

        res = tools.get_doctor_queue(ctx)
        assert res["doctor_name"] == "Dr. Ahmed Hassan"
        assert res["waiting_count"] == 1
        assert res["currently_waiting"][0]["ticket_number"] == "A-12"

