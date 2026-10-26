import { useState } from 'react';
import { useLang } from '@/i18n';
import { cn } from '@/lib/utils';
import type { DeptSnapshot } from '@/hooks/useOpsSnapshot';
import {
  IconActivity,
  IconAlertCircle,
  IconClock,
  IconUsers,
  IconX,
} from '@/components/ui/icons';

interface RoomData {
  id: string;
  nameAr: string;
  nameEn: string;
  code: string;
  current: number;
  capacity: number;
  x: number;
  y: number;
  w: number;
  h: number;
  status: 'normal' | 'busy' | 'over';
  avgWait: number;
  doctorOnDuty?: string;
}

interface HospitalFloorViewProps {
  departments?: DeptSnapshot[];
  onSelectDepartment?: (deptId: string) => void;
}

export function HospitalFloorView({ departments, onSelectDepartment }: HospitalFloorViewProps) {
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const [level, setLevel] = useState<'l1' | 'l2' | 'l3'>('l1');
  const [selectedRoomId, setSelectedRoomId] = useState<string | null>(null);
  const [zoom, setZoom] = useState<number>(1);

  // Dynamic room definitions mapped to layout
  const rooms: RoomData[] = [
    {
      id: 'radiology',
      nameAr: 'قسم الأشعة والتصوير',
      nameEn: 'Radiology',
      code: 'RAD-12',
      current: 12,
      capacity: 10,
      x: 20,
      y: 20,
      w: 120,
      h: 90,
      status: 'over',
      avgWait: 46,
      doctorOnDuty: isAr ? 'د. شريف عادل' : 'Dr. Sherif Adel',
    },
    {
      id: 'lab',
      nameAr: 'المختبر والتحاليل',
      nameEn: 'Laboratory',
      code: 'LAB-06',
      current: 6,
      capacity: 8,
      x: 160,
      y: 20,
      w: 100,
      h: 90,
      status: 'normal',
      avgWait: 25,
      doctorOnDuty: isAr ? 'د. مروة كمال' : 'Dr. Marwa Kamal',
    },
    {
      id: 'pharmacy',
      nameAr: 'الصيدلية الرئيسية',
      nameEn: 'Pharmacy',
      code: 'PHR-04',
      current: 4,
      capacity: 8,
      x: 280,
      y: 20,
      w: 120,
      h: 90,
      status: 'normal',
      avgWait: 14,
      doctorOnDuty: isAr ? 'د. منى حلمي' : 'Dr. Mona Helmy',
    },
    {
      id: 'triage',
      nameAr: 'غرفة الفرز والتمريض',
      nameEn: 'Triage Station',
      code: 'TRG-08',
      current: 8,
      capacity: 12,
      x: 20,
      y: 130,
      w: 120,
      h: 80,
      status: 'normal',
      avgWait: 12,
      doctorOnDuty: isAr ? 'م. هدى ناصر' : 'Nurse Huda',
    },
    {
      id: 'lobby',
      nameAr: 'البهو واستراحة الانتظار',
      nameEn: 'Central Lobby',
      code: 'LOBBY',
      current: 24,
      capacity: 50,
      x: 160,
      y: 130,
      w: 100,
      h: 80,
      status: 'normal',
      avgWait: 0,
    },
    {
      id: 'doctor',
      nameAr: 'عيادات الكشف والاستشارة',
      nameEn: 'Doctor Clinics',
      code: 'DOC-14',
      current: 14,
      capacity: 16,
      x: 280,
      y: 130,
      w: 120,
      h: 80,
      status: 'busy',
      avgWait: 28,
      doctorOnDuty: isAr ? 'د. أحمد فؤاد' : 'Dr. Ahmed Fouad',
    },
    {
      id: 'registration',
      nameAr: 'الاستقبال والتسجيل',
      nameEn: 'Registration',
      code: 'REG-05',
      current: 5,
      capacity: 10,
      x: 20,
      y: 230,
      w: 120,
      h: 80,
      status: 'normal',
      avgWait: 6,
      doctorOnDuty: isAr ? 'أ. تامر رفعت' : 'Tamer Refaat',
    },
    {
      id: 'discharge',
      nameAr: 'مكتب الخروج والدفع',
      nameEn: 'Discharge',
      code: 'DIS-04',
      current: 4,
      capacity: 8,
      x: 280,
      y: 230,
      w: 120,
      h: 80,
      status: 'normal',
      avgWait: 8,
    },
  ];

  const selectedRoom = rooms.find((r) => r.id === selectedRoomId);

  return (
    <div className="relative flex flex-col rounded-2xl border border-slate-200/80 bg-white/90 p-4 shadow-sm backdrop-blur-xl dark:border-white/[0.08] dark:bg-slate-900/60">
      {/* Header controls: Level selector + Zoom buttons */}
      <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 pb-3 dark:border-white/5">
        <div>
          <div className="flex items-center gap-2">
            <span className="flex h-2.5 w-2.5 rounded-full bg-teal-500 animate-pulse" />
            <h3 className="text-sm font-extrabold text-slate-900 dark:text-white">
              {isAr ? 'المخطط الحي للمستشفى (Hospital Floor View)' : 'Hospital Floor View'}
            </h3>
          </div>
          <p className="mt-0.5 text-xs text-slate-500 dark:text-slate-400">
            {isAr ? 'محاكاة ثلاثية الأبعاد لإشغال الغرف ومناطق الكشف' : 'Digital twin representation of floor occupancy'}
          </p>
        </div>

        <div className="flex items-center gap-2">
          {/* Level Dropdown */}
          <select
            value={level}
            onChange={(e) => setLevel(e.target.value as any)}
            className="rounded-xl border border-slate-200 bg-slate-50 px-3 py-1.5 text-xs font-bold text-slate-700 transition-colors focus:border-teal-500 focus:outline-none dark:border-slate-800 dark:bg-slate-800/80 dark:text-slate-200"
            aria-label={isAr ? 'اختر الطابق' : 'Select floor level'}
          >
            <option value="l1">{isAr ? 'الطابق الأول — العيادات والاستقبال' : 'Level 1 – Main Floor'}</option>
            <option value="l2">{isAr ? 'الطابق الثاني — الأقسام الداخلية' : 'Level 2 – Inpatient Wards'}</option>
            <option value="l3">{isAr ? 'الطابق الثالث — الرعاية والعمليات' : 'Level 3 – Surgical & ICU'}</option>
          </select>

          {/* Zoom controls */}
          <div className="flex items-center rounded-xl border border-slate-200 bg-slate-50 p-0.5 dark:border-slate-800 dark:bg-slate-800/80">
            <button
              type="button"
              onClick={() => setZoom((z) => Math.min(1.4, z + 0.1))}
              className="p-1 text-slate-500 hover:text-slate-800 dark:hover:text-white"
              title={isAr ? 'تكبير' : 'Zoom In'}
            >
              +
            </button>
            <button
              type="button"
              onClick={() => setZoom(1)}
              className="px-1 text-[10px] font-bold text-slate-400 hover:text-slate-700 dark:hover:text-slate-200"
              title={isAr ? 'إعادة الضبط' : 'Reset'}
            >
              1x
            </button>
            <button
              type="button"
              onClick={() => setZoom((z) => Math.max(0.8, z - 0.1))}
              className="p-1 text-slate-500 hover:text-slate-800 dark:hover:text-white"
              title={isAr ? 'تصغير' : 'Zoom Out'}
            >
              -
            </button>
          </div>
        </div>
      </div>

      {/* SVG Architectural Floor Canvas:
          Responsively auto-scales with viewBox so it NEVER overflows mobile screens!
      */}
      <div className="relative mt-3 overflow-hidden rounded-xl bg-slate-50/80 p-2 dark:bg-[#070e1b]/80 min-h-[260px] flex items-center justify-center">
        <svg
          viewBox="0 0 420 330"
          className="h-auto w-full max-h-[320px] transition-transform duration-200"
          style={{ transform: `scale(${zoom})`, transformOrigin: 'center center' }}
          aria-label={isAr ? 'مخطط الطابق الحي' : 'Live floor schematic'}
        >
          {/* Floor boundary & corridor outlines */}
          <rect x="10" y="10" width="400" height="310" rx="14" fill="none" stroke="currentColor" className="text-slate-300 dark:text-slate-700/80" strokeWidth="2" strokeDasharray="4 4" />

          {/* Central corridor guide lines */}
          <line x1="150" y1="20" x2="150" y2="310" stroke="currentColor" className="text-slate-200 dark:text-slate-800" strokeWidth="1.5" />
          <line x1="270" y1="20" x2="270" y2="310" stroke="currentColor" className="text-slate-200 dark:text-slate-800" strokeWidth="1.5" />

          {/* Render individual rooms */}
          {rooms.map((room) => {
            const isSelected = selectedRoomId === room.id;
            const isOver = room.status === 'over';
            const isBusy = room.status === 'busy';

            // Room background and border colors matching Image 2
            const fillColor = isOver
              ? 'rgba(244, 63, 94, 0.14)'
              : isBusy
              ? 'rgba(245, 158, 11, 0.12)'
              : room.id === 'lobby'
              ? 'rgba(148, 163, 184, 0.08)'
              : 'rgba(16, 185, 129, 0.12)';

            const strokeColor = isSelected
              ? '#14b8a6'
              : isOver
              ? '#f43f5e'
              : isBusy
              ? '#f59e0b'
              : room.id === 'lobby'
              ? '#94a3b8'
              : '#10b981';

            const textColor = isOver
              ? '#e11d48'
              : isBusy
              ? '#d97706'
              : room.id === 'lobby'
              ? '#64748b'
              : '#059669';

            return (
              <g
                key={room.id}
                onClick={() => setSelectedRoomId(isSelected ? null : room.id)}
                className="cursor-pointer transition-all hover:opacity-90"
              >
                {/* Room box */}
                <rect
                  x={room.x}
                  y={room.y}
                  width={room.w}
                  height={room.h}
                  rx="10"
                  fill={fillColor}
                  stroke={strokeColor}
                  strokeWidth={isSelected ? 2.5 : 1.5}
                  className="transition-all"
                />

                {/* Room Label */}
                <text
                  x={room.x + room.w / 2}
                  y={room.y + 30}
                  textAnchor="middle"
                  fill={textColor}
                  fontSize="11.5"
                  fontWeight="bold"
                >
                  {isAr ? room.nameAr.split(' ')[0] : room.nameEn}
                </text>

                {/* Occupancy ratio (e.g. 12/10) */}
                {room.id !== 'lobby' && (
                  <text
                    x={room.x + room.w / 2}
                    y={room.y + 50}
                    textAnchor="middle"
                    fill={textColor}
                    fontSize="13"
                    fontWeight="900"
                  >
                    {room.current}/{room.capacity}
                  </text>
                )}

                {/* Sub status pill */}
                {room.id !== 'lobby' && (
                  <text
                    x={room.x + room.w / 2}
                    y={room.y + 68}
                    textAnchor="middle"
                    fill={textColor}
                    fontSize="8.5"
                    opacity={0.8}
                    fontWeight="600"
                  >
                    {isOver ? (isAr ? 'تكدس زائد' : 'Over Capacity') : isBusy ? (isAr ? 'ضغط مرتفع' : 'Busy') : (isAr ? 'طبيعي' : 'Normal')}
                  </text>
                )}

                {/* Pulse indicator for selected room */}
                {isSelected && (
                  <circle cx={room.x + room.w - 12} cy={room.y + 14} r="4" fill="#14b8a6" className="animate-ping" />
                )}
              </g>
            );
          })}
        </svg>

        {/* Selected Room Floating Quick Peek Modal (Mobile & Desktop friendly) */}
        {selectedRoom && (
          <div className="absolute inset-x-2 bottom-2 z-20 rounded-xl border border-teal-500/40 bg-white/95 p-3.5 shadow-xl backdrop-blur-xl dark:bg-slate-900/95 sm:inset-x-4">
            <div className="flex items-start justify-between gap-2">
              <div>
                <div className="flex items-center gap-2">
                  <span
                    className={cn(
                      'h-2.5 w-2.5 rounded-full',
                      selectedRoom.status === 'over' ? 'bg-rose-500 animate-ping' : selectedRoom.status === 'busy' ? 'bg-amber-500' : 'bg-emerald-500'
                    )}
                  />
                  <h4 className="text-sm font-black text-slate-900 dark:text-white">
                    {isAr ? selectedRoom.nameAr : selectedRoom.nameEn}
                  </h4>
                  <span className="rounded-md bg-slate-100 px-1.5 py-0.5 text-[10px] font-mono text-slate-500 dark:bg-slate-800">
                    {selectedRoom.code}
                  </span>
                </div>
                {selectedRoom.doctorOnDuty && (
                  <p className="mt-0.5 text-xs text-slate-500 dark:text-slate-400">
                    {isAr ? 'الطبيب المناوب:' : 'On Duty:'} <span className="font-bold text-slate-700 dark:text-slate-200">{selectedRoom.doctorOnDuty}</span>
                  </p>
                )}
              </div>
              <button
                type="button"
                onClick={() => setSelectedRoomId(null)}
                className="p-1 text-slate-400 hover:text-slate-600 dark:hover:text-slate-200"
              >
                <IconX size={15} />
              </button>
            </div>

            <div className="mt-3 grid grid-cols-3 gap-2 border-t border-slate-100 pt-2 text-center text-xs dark:border-white/5">
              <div>
                <p className="text-[10px] text-slate-400">{isAr ? 'الموجودون حالياً' : 'Occupancy'}</p>
                <p className="text-sm font-black text-slate-900 dark:text-white">
                  {selectedRoom.current} / {selectedRoom.capacity}
                </p>
              </div>
              <div>
                <p className="text-[10px] text-slate-400">{isAr ? 'متوسط الانتظار' : 'Avg Wait'}</p>
                <p className="text-sm font-black text-teal-600 dark:text-teal-400">
                  {selectedRoom.avgWait} {isAr ? 'د' : 'min'}
                </p>
              </div>
              <div>
                <p className="text-[10px] text-slate-400">{isAr ? 'الحالة التشغيلية' : 'Status'}</p>
                <p
                  className={cn(
                    'text-xs font-black',
                    selectedRoom.status === 'over' ? 'text-rose-600 dark:text-rose-400' : selectedRoom.status === 'busy' ? 'text-amber-600 dark:text-amber-400' : 'text-emerald-600 dark:text-emerald-400'
                  )}
                >
                  {selectedRoom.status === 'over' ? (isAr ? 'تكدس زائد' : 'Over Capacity') : selectedRoom.status === 'busy' ? (isAr ? 'ضغط مرتفع' : 'Busy') : (isAr ? 'طبيعي' : 'Normal')}
                </p>
              </div>
            </div>
          </div>
        )}
      </div>

      {/* Legend Footer (matches Image 2: Normal, Busy, Over Capacity) */}
      <div className="mt-3 flex flex-wrap items-center justify-between gap-2 border-t border-slate-100 pt-2.5 text-xs dark:border-white/5">
        <div className="flex items-center gap-4">
          <span className="flex items-center gap-1.5 text-[11px] font-semibold text-slate-600 dark:text-slate-300">
            <span className="h-2.5 w-2.5 rounded-full bg-emerald-500" />
            <span>{isAr ? 'طبيعي (< 80%)' : 'Normal'}</span>
          </span>
          <span className="flex items-center gap-1.5 text-[11px] font-semibold text-slate-600 dark:text-slate-300">
            <span className="h-2.5 w-2.5 rounded-full bg-amber-500" />
            <span>{isAr ? 'مشغول (80-100%)' : 'Busy'}</span>
          </span>
          <span className="flex items-center gap-1.5 text-[11px] font-semibold text-slate-600 dark:text-slate-300">
            <span className="h-2.5 w-2.5 rounded-full bg-rose-500 animate-pulse" />
            <span>{isAr ? 'تكدس زائد (> 100%)' : 'Over Capacity'}</span>
          </span>
        </div>

        <p className="text-[10px] text-slate-400">
          {isAr ? 'انقر على أي غرفة لمعاينة تفاصيلها الحية' : 'Tap any room to inspect metrics'}
        </p>
      </div>
    </div>
  );
}
