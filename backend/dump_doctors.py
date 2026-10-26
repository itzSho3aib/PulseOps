import sys
sys.stdout.reconfigure(encoding='utf-8')
sys.path.insert(0, r'D:\pulseops\backend')
from app.database.session import SessionLocal
from app.models.people import Doctor
from app.models.identity import User
from app.models.hospital import Hospital, Department

db = SessionLocal()
docs = db.query(Doctor, User, Department, Hospital).join(User, Doctor.user_id == User.id).join(Department, Doctor.department_id == Department.id).join(Hospital, Doctor.hospital_id == Hospital.id).all()

for d, u, dept, h in docs:
    print(f'{d.id} | {u.full_name} | {dept.name} | {h.name}')
