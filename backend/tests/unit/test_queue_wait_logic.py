import uuid
from datetime import date, datetime, time, timezone
from unittest.mock import MagicMock, patch

import pytest

from app.models.appointments import Appointment
from app.models.enums import QueueEntryStatus
from app.models.people import Doctor
from app.models.queue import Queue, QueueEntry
from app.services import queue_service


class TestQueueWaitLogic:
    def test_scenario_1_future_appointment_not_zero_wait(self):
        """
        الوقت الحالي 4:09 م، وموعد الحجز 4:30 م، والمريض رقم 1:
        يجب عرض أن الموعد متبقٍ عليه 21 دقيقة، مع توضيح حالة الانتظار الفعلية بصورة منفصلة،
        وعدم عرض 0 دقيقة.
        """
        db = MagicMock()
        mock_hospital = MagicMock()
        mock_hospital.timezone = "Africa/Cairo"

        # Current hospital local time: 2026-10-10 16:09:00 (Cairo)
        tz = timezone.utc
        now_mock = datetime(2026, 10, 10, 16, 9, 0, tzinfo=tz)

        queue = Queue(
            id=uuid.uuid4(),
            hospital_id=uuid.uuid4(),
            department_id=uuid.uuid4(),
            queue_date=date(2026, 10, 10),
            status="OPEN",
        )

        doc_id = uuid.uuid4()
        mock_doc = MagicMock()
        mock_doc.id = doc_id
        mock_doc.consultation_minutes = 20

        appt = Appointment(
            id=uuid.uuid4(),
            hospital_id=queue.hospital_id,
            patient_id=uuid.uuid4(),
            doctor_id=doc_id,
            department_id=queue.department_id,
            appointment_date=date(2026, 10, 10),
            start_time=time(16, 30),
            end_time=time(17, 0),
            status="ARRIVED",
        )

        entry = QueueEntry(
            id=uuid.uuid4(),
            queue_id=queue.id,
            appointment_id=appt.id,
            patient_id=appt.patient_id,
            doctor_id=doc_id,
            entry_type="BOOKED",
            status="WAITING",
            ticket_number=1,
            position=1,
            arrival_time=datetime(2026, 10, 10, 16, 9, 0, tzinfo=tz),
        )
        entry.appointment = appt

        # Mock db queries
        db.get.side_effect = lambda model, obj_id: mock_doc if model == Doctor else None

        with patch("app.services.queue_service._hospital", return_value=mock_hospital), \
             patch("app.services.queue_service.local_now", return_value=now_mock), \
             patch("app.services.queue_service.local_datetime", return_value=datetime(2026, 10, 10, 16, 30, 0, tzinfo=tz)), \
             patch("app.services.queue_service._active_entries", return_value=[entry]), \
             patch("app.services.queue_service._avg_service_minutes", return_value=20.0):

            queue_service._estimate_waits(db, queue)

            # Verification of Scenario 1:
            assert entry.is_future_appointment is True
            assert entry.time_until_appointment_minutes == 21
            assert entry.appointment_time == "16:30"
            assert entry.people_ahead == 0
            assert entry.can_enter_now is False
            assert entry.queue_state_label == "BEFORE_APPOINTMENT"
            # Crucial: estimated_wait_minutes must NOT be 0! It must reflect remaining time to appointment (21)
            assert entry.estimated_wait_minutes == 21
            assert entry.doctor_delay_minutes == 0

    def test_scenario_2_appointment_time_arrived_not_auto_enter(self):
        """
        موعد الحجز حان والطبيب لم يبدأ الكشف: لا تعرض أن الدخول متاح تلقائيًا.
        """
        db = MagicMock()
        mock_hospital = MagicMock()
        mock_hospital.timezone = "Africa/Cairo"

        # Current time: exactly at appointment time (16:30)
        tz = timezone.utc
        now_mock = datetime(2026, 10, 10, 16, 30, 0, tzinfo=tz)

        queue = Queue(
            id=uuid.uuid4(),
            hospital_id=uuid.uuid4(),
            department_id=uuid.uuid4(),
            queue_date=date(2026, 10, 10),
            status="OPEN",
        )

        doc_id = uuid.uuid4()
        mock_doc = MagicMock()
        mock_doc.id = doc_id
        mock_doc.consultation_minutes = 20

        appt = Appointment(
            id=uuid.uuid4(),
            hospital_id=queue.hospital_id,
            patient_id=uuid.uuid4(),
            doctor_id=doc_id,
            department_id=queue.department_id,
            appointment_date=date(2026, 10, 10),
            start_time=time(16, 30),
            end_time=time(17, 0),
            status="ARRIVED",
        )

        entry = QueueEntry(
            id=uuid.uuid4(),
            queue_id=queue.id,
            appointment_id=appt.id,
            patient_id=appt.patient_id,
            doctor_id=doc_id,
            entry_type="BOOKED",
            status="WAITING",
            ticket_number=1,
            position=1,
            arrival_time=datetime(2026, 10, 10, 16, 25, 0, tzinfo=tz),
        )
        entry.appointment = appt

        db.get.side_effect = lambda model, obj_id: mock_doc if model == Doctor else None

        with patch("app.services.queue_service._hospital", return_value=mock_hospital), \
             patch("app.services.queue_service.local_now", return_value=now_mock), \
             patch("app.services.queue_service.local_datetime", return_value=datetime(2026, 10, 10, 16, 30, 0, tzinfo=tz)), \
             patch("app.services.queue_service._active_entries", return_value=[entry]), \
             patch("app.services.queue_service._avg_service_minutes", return_value=20.0):

            queue_service._estimate_waits(db, queue)

            # Verification:
            assert entry.can_enter_now is False  # Cannot enter automatically!
            assert entry.queue_state_label == "WAITING"
            assert entry.is_future_appointment is False

    def test_scenario_3_doctor_delayed(self):
        """
        الطبيب متأخر: اعرض حالة التأخير وحدّث التقدير.
        """
        db = MagicMock()
        mock_hospital = MagicMock()
        mock_hospital.timezone = "Africa/Cairo"

        # Current time: 16:09
        tz = timezone.utc
        now_mock = datetime(2026, 10, 10, 16, 9, 0, tzinfo=tz)

        queue = Queue(
            id=uuid.uuid4(),
            hospital_id=uuid.uuid4(),
            department_id=uuid.uuid4(),
            queue_date=date(2026, 10, 10),
            status="OPEN",
        )

        doc_id = uuid.uuid4()
        mock_doc = MagicMock()
        mock_doc.id = doc_id
        mock_doc.consultation_minutes = 20

        # Patient 1 is inside (IN_SERVICE) and has 15 minutes left
        entry_inside = QueueEntry(
            id=uuid.uuid4(),
            queue_id=queue.id,
            patient_id=uuid.uuid4(),
            doctor_id=doc_id,
            status="IN_SERVICE",
            ticket_number=1,
            position=1,
            arrival_time=datetime(2026, 10, 10, 15, 50, 0, tzinfo=tz),
            service_start=datetime(2026, 10, 10, 16, 0, 0, tzinfo=tz),  # started 9 mins ago, 11 mins left
        )

        # Patient 2 is waiting ahead with appointment (takes 20 mins)
        entry_ahead = QueueEntry(
            id=uuid.uuid4(),
            queue_id=queue.id,
            patient_id=uuid.uuid4(),
            doctor_id=doc_id,
            status="WAITING",
            ticket_number=2,
            position=2,
            arrival_time=datetime(2026, 10, 10, 16, 5, 0, tzinfo=tz),
        )

        # Patient 3 is our test subject (appointment at 16:30, 21 mins from now)
        # But doctor has 11m + 20m = 31m of consultations ahead! (finished at 16:40, 10m delayed past 16:30)
        appt3 = Appointment(
            id=uuid.uuid4(),
            hospital_id=queue.hospital_id,
            patient_id=uuid.uuid4(),
            doctor_id=doc_id,
            department_id=queue.department_id,
            appointment_date=date(2026, 10, 10),
            start_time=time(16, 30),
            end_time=time(17, 0),
            status="ARRIVED",
        )

        entry3 = QueueEntry(
            id=uuid.uuid4(),
            queue_id=queue.id,
            appointment_id=appt3.id,
            patient_id=appt3.patient_id,
            doctor_id=doc_id,
            entry_type="BOOKED",
            status="WAITING",
            ticket_number=3,
            position=3,
            arrival_time=datetime(2026, 10, 10, 16, 9, 0, tzinfo=tz),
        )
        entry3.appointment = appt3

        db.get.side_effect = lambda model, obj_id: mock_doc if model == Doctor else None

        with patch("app.services.queue_service._hospital", return_value=mock_hospital), \
             patch("app.services.queue_service.local_now", return_value=now_mock), \
             patch("app.services.queue_service.local_datetime", return_value=datetime(2026, 10, 10, 16, 30, 0, tzinfo=tz)), \
             patch("app.services.queue_service._active_entries", return_value=[entry_inside, entry_ahead, entry3]), \
             patch("app.services.queue_service._avg_service_minutes", return_value=20.0):

            queue_service._estimate_waits(db, queue)

            # Verification of delay:
            assert entry3.people_ahead == 2
            assert entry3.queue_state_label == "DOCTOR_DELAYED"
            assert entry3.doctor_delay_minutes > 0
            assert entry3.estimated_wait_minutes > 21
            assert entry3.can_enter_now is False

    def test_scenario_4_called_patient_can_enter(self):
        """
        الطبيب استدعى المريض: حدّث الحالة لـ CALLED ومكن الدخول الآن.
        """
        db = MagicMock()
        mock_hospital = MagicMock()
        mock_hospital.timezone = "Africa/Cairo"

        tz = timezone.utc
        now_mock = datetime(2026, 10, 10, 16, 30, 0, tzinfo=tz)

        queue = Queue(
            id=uuid.uuid4(),
            hospital_id=uuid.uuid4(),
            department_id=uuid.uuid4(),
            queue_date=date(2026, 10, 10),
            status="OPEN",
        )

        doc_id = uuid.uuid4()
        mock_doc = MagicMock()
        mock_doc.id = doc_id
        mock_doc.consultation_minutes = 20

        entry = QueueEntry(
            id=uuid.uuid4(),
            queue_id=queue.id,
            patient_id=uuid.uuid4(),
            doctor_id=doc_id,
            status="CALLED",
            ticket_number=1,
            position=1,
            arrival_time=datetime(2026, 10, 10, 16, 15, 0, tzinfo=tz),
            called_time=datetime(2026, 10, 10, 16, 30, 0, tzinfo=tz),
        )

        db.get.side_effect = lambda model, obj_id: mock_doc if model == Doctor else None

        with patch("app.services.queue_service._hospital", return_value=mock_hospital), \
             patch("app.services.queue_service.local_now", return_value=now_mock), \
             patch("app.services.queue_service._active_entries", return_value=[entry]), \
             patch("app.services.queue_service._avg_service_minutes", return_value=20.0):

            queue_service._estimate_waits(db, queue)

            assert entry.can_enter_now is True
            assert entry.queue_state_label == "CALLED"
            assert entry.estimated_wait_minutes == 0
            assert entry.estimated_wait_status == "READY"

    def test_scenario_5_dynamic_wait_from_arrival_time(self):
        """
        التحقق من أن وقت الانتظار ديناميكي ومتغير مع مرور الوقت منذ الحضور:
        - المريض حضر الساعة 16:00:00.
        - في الساعة 16:15:00، وقت الانتظار المنقضي 15 دقيقة، والكشف الجاري متبقٍ منه 10 دقائق (20 - 10).
        - في الساعة 16:20:00، وقت الانتظار المنقضي 20 دقيقة، والكشف الجاري متبقٍ منه 5 دقائق (20 - 15).
        """
        db = MagicMock()
        mock_hospital = MagicMock()
        mock_hospital.timezone = "Africa/Cairo"
        tz = timezone.utc

        queue = Queue(
            id=uuid.uuid4(),
            hospital_id=uuid.uuid4(),
            department_id=uuid.uuid4(),
            queue_date=date(2026, 10, 10),
            status="OPEN",
        )

        doc_id = uuid.uuid4()
        mock_doc = MagicMock()
        mock_doc.id = doc_id
        mock_doc.consultation_minutes = 20
        db.get.side_effect = lambda model, obj_id: mock_doc if model == Doctor else None

        # Patient 1 currently in service, started at 16:05
        entry_in_service = QueueEntry(
            id=uuid.uuid4(),
            queue_id=queue.id,
            patient_id=uuid.uuid4(),
            doctor_id=doc_id,
            status="IN_SERVICE",
            ticket_number=1,
            position=1,
            arrival_time=datetime(2026, 10, 10, 16, 0, 0, tzinfo=tz),
            service_start=datetime(2026, 10, 10, 16, 5, 0, tzinfo=tz),
        )

        # Patient 2 waiting in line, arrived at 16:00
        entry_waiting = QueueEntry(
            id=uuid.uuid4(),
            queue_id=queue.id,
            patient_id=uuid.uuid4(),
            doctor_id=doc_id,
            status="WAITING",
            ticket_number=2,
            position=2,
            arrival_time=datetime(2026, 10, 10, 16, 0, 0, tzinfo=tz),
        )

        # Point in time 1: 16:15 (15 mins after arrival, 10 mins into consultation)
        now_1615 = datetime(2026, 10, 10, 16, 15, 0, tzinfo=tz)
        with patch("app.services.queue_service._hospital", return_value=mock_hospital), \
             patch("app.services.queue_service.local_now", return_value=now_1615), \
             patch("app.services.queue_service._active_entries", return_value=[entry_in_service, entry_waiting]), \
             patch("app.services.queue_service._avg_service_minutes", return_value=20.0):

            queue_service._estimate_waits(db, queue)

            assert entry_waiting.waiting_elapsed_minutes == 15
            # 20 avg - 10 elapsed = 10 mins remaining
            assert entry_waiting.estimated_wait_minutes == 10

        # Point in time 2: 16:20 (20 mins after arrival, 15 mins into consultation)
        now_1620 = datetime(2026, 10, 10, 16, 20, 0, tzinfo=tz)
        with patch("app.services.queue_service._hospital", return_value=mock_hospital), \
             patch("app.services.queue_service.local_now", return_value=now_1620), \
             patch("app.services.queue_service._active_entries", return_value=[entry_in_service, entry_waiting]), \
             patch("app.services.queue_service._avg_service_minutes", return_value=20.0):

            queue_service._estimate_waits(db, queue)

            assert entry_waiting.waiting_elapsed_minutes == 20
            # 20 avg - 15 elapsed = 5 mins remaining
            assert entry_waiting.estimated_wait_minutes == 5
