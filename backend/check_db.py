from app.database.session import SessionLocal
from app.models.people import Doctor, Patient
from app.models.identity import User
from app.models.appointments import Appointment

db = SessionLocal()
sara = db.query(User).filter(User.email == "patient.sara@pulseops.dev").first()
if sara:
    patient = db.query(Patient).filter(Patient.user_id == sara.id).first()
    print("Sara user id:", sara.id, "Patient id:", patient.id if patient else None)
    if patient:
        appts = db.query(Appointment).filter(Appointment.patient_id == patient.id, Appointment.status != "CANCELLED").all()
        print(f"Non-cancelled appointments for Sara: {len(appts)}")
        for a in appts:
            print(a.id, a.appointment_date, a.start_time, a.status, a.doctor.user.full_name)
db.close()
