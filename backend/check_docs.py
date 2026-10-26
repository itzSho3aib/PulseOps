import sys
import os
sys.path.insert(0, r"D:\pulseops\backend")

from app.database.session import SessionLocal
from app.models.people import Doctor
from app.models.identity import User
from app.models.hospital import Department, Hospital

db = SessionLocal()
docs = db.query(Doctor, User, Department, Hospital)\
    .join(User, Doctor.user_id==User.id)\
    .join(Department, Doctor.department_id==Department.id)\
    .join(Hospital, Doctor.hospital_id==Hospital.id)\
    .filter(Doctor.deleted_at.is_(None))\
    .all()

print(f"Total doctors in DB: {len(docs)}")
for d in docs:
    print(f"ID: {d.Doctor.id} | User: {d.User.full_name} | Email: {d.User.email} | Dept: {d.Department.name} ({d.Department.id}) | Hospital: {d.Hospital.name} ({d.Hospital.id})")
