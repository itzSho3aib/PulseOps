import { useQuery } from '@tanstack/react-query';
import { useMemo } from 'react';
import { appointmentsApi } from '@/api/appointments';
import { queuesApi } from '@/api/queues';
import { todayStr } from '@/lib/utils';
import type { Appointment, Queue, QueueEntry } from '@/types/api';

export type LoadLevel = 'normal' | 'elevated' | 'high';

export interface DeptSnapshot {
  id: string;
  name: string;
  total: number;
  waiting: number;
  inService: number;
  done: number;
  late: number;
  noShow: number;
  avgWaitMin: number | null;
  staffOnDuty: number;
  /** Appointments per hour for the last 8 hours (sparkline). */
  series: number[];
  level: LoadLevel;
}

export interface FlowSnapshot {
  expected: number; // booked / confirmed, not yet arrived
  late: number; // expected but their slot already passed
  waiting: number; // arrived / waiting
  inConsultation: number;
  completed: number;
  noShow: number;
  cancelled: number;
  total: number;
}

export interface OpsSnapshot {
  loading: boolean;
  error: boolean;
  refetch: () => void;
  appointments: Appointment[];
  queues: Queue[];
  departments: DeptSnapshot[];
  flow: FlowSnapshot;
  avgWaitMin: number | null;
  /** Appointments per hour today, indexed by hour (0-23). */
  hourly: number[];
}

const hhmm = (v: string | null | undefined) => String(v ?? '').slice(0, 5);

function minutesBetween(a?: string | null, b?: string | null): number | null {
  if (!a || !b) return null;
  const d = (new Date(b).getTime() - new Date(a).getTime()) / 60000;
  return Number.isFinite(d) && d >= 0 ? d : null;
}

function entryWait(e: QueueEntry, now: number): number | null {
  if (e.service_start || e.called_time) return minutesBetween(e.arrival_time, e.service_start ?? e.called_time);
  if (e.status === 'WAITING') {
    const d = (now - new Date(e.arrival_time).getTime()) / 60000;
    return Number.isFinite(d) && d >= 0 ? d : null;
  }
  return null;
}

function levelFor(waiting: number, avgWait: number | null): LoadLevel {
  if (waiting >= 8 || (avgWait ?? 0) >= 35) return 'high';
  if (waiting >= 4 || (avgWait ?? 0) >= 20) return 'elevated';
  return 'normal';
}

async function fetchAllToday(departmentId?: string | null): Promise<Appointment[]> {
  const date = todayStr();
  const params: Record<string, any> = { date, page: 1, page_size: 100 };
  if (departmentId) params.department_id = departmentId;
  const first = await appointmentsApi.list(params);
  const pages = Math.min(Math.ceil((first.total ?? first.items.length) / 100), 6);
  if (pages <= 1) return first.items;
  const rest = await Promise.all(
    Array.from({ length: pages - 1 }, (_, i) => appointmentsApi.list({ ...params, page: i + 2, page_size: 100 })),
  );
  return [...first.items, ...rest.flatMap((r) => r.items)];
}

/**
 * Live "today" picture of the active hospital, derived only from endpoints every
 * operational role may read (appointments:read:all + queue:read). Optionally scoped
 * to one department (department managers).
 */
export function useOpsSnapshot(opts: { departmentId?: string | null; refetchMs?: number } = {}): OpsSnapshot {
  const { departmentId, refetchMs = 30_000 } = opts;

  const apptQuery = useQuery({
    queryKey: ['ops', 'appointments-today', departmentId ?? 'all'],
    queryFn: () => fetchAllToday(departmentId),
    refetchInterval: refetchMs,
  });
  const queueQuery = useQuery({
    queryKey: ['ops', 'queues-today', departmentId ?? 'all'],
    queryFn: () => queuesApi.list(departmentId ? { department_id: departmentId } : {}),
    refetchInterval: refetchMs,
  });

  const snapshot = useMemo(() => {
    const now = Date.now();
    const nowHHMM = new Date().toTimeString().slice(0, 5);
    const nowHour = new Date().getHours();
    const inScope = <T extends { department?: { id: string } | null }>(x: T) =>
      !departmentId || x.department?.id === departmentId;

    const appointments = (apptQuery.data ?? []).filter(inScope);
    const queues = (queueQuery.data ?? []).filter((q) => !departmentId || q.department?.id === departmentId);

    const byDept = new Map<string, DeptSnapshot>();
    const ensure = (id: string, name: string) => {
      let d = byDept.get(id);
      if (!d) {
        d = {
          id, name, total: 0, waiting: 0, inService: 0, done: 0, late: 0, noShow: 0,
          avgWaitMin: null, staffOnDuty: 0, series: Array(8).fill(0), level: 'normal',
        };
        byDept.set(id, d);
      }
      return d;
    };

    const staff = new Map<string, Set<string>>();
    const flow: FlowSnapshot = {
      expected: 0, late: 0, waiting: 0, inConsultation: 0, completed: 0, noShow: 0, cancelled: 0, total: 0,
    };
    const hourly = Array(24).fill(0) as number[];

    for (const a of appointments) {
      const dept = ensure(a.department?.id ?? 'x', a.department?.name ?? '—');
      const start = hhmm(a.start_time);
      const hour = Number(start.slice(0, 2));
      if (a.status === 'CANCELLED' || a.status === 'RESCHEDULED') {
        flow.cancelled += 1;
        continue;
      }
      flow.total += 1;
      dept.total += 1;
      if (Number.isFinite(hour)) {
        hourly[hour] += 1;
        const idx = 7 - (nowHour - hour);
        if (idx >= 0 && idx < 8) dept.series[idx] += 1;
      }
      if (a.doctor?.id) {
        const within = Math.abs(hour - nowHour) <= 1;
        if (within && a.status !== 'NO_SHOW') {
          if (!staff.has(dept.id)) staff.set(dept.id, new Set());
          staff.get(dept.id)!.add(a.doctor.id);
        }
      }
      switch (a.status) {
        case 'BOOKED':
        case 'CONFIRMED':
          if (start && start < nowHHMM) {
            flow.late += 1;
            dept.late += 1;
          } else flow.expected += 1;
          break;
        case 'ARRIVED':
        case 'WAITING':
          flow.waiting += 1;
          break;
        case 'IN_CONSULTATION':
          flow.inConsultation += 1;
          break;
        case 'COMPLETED':
          flow.completed += 1;
          break;
        case 'NO_SHOW':
          flow.noShow += 1;
          dept.noShow += 1;
          break;
      }
    }

    const waits: number[] = [];
    for (const q of queues) {
      const id = q.department?.id ?? 'x';
      const dept = ensure(id, q.department?.name ?? '—');
      const deptWaits: number[] = [];
      for (const e of q.entries) {
        if (e.status === 'WAITING' || e.status === 'CALLED') dept.waiting += 1;
        else if (e.status === 'IN_SERVICE') dept.inService += 1;
        else if (e.status === 'DONE') dept.done += 1;
        const w = entryWait(e, now);
        if (w != null) deptWaits.push(w);
        if (e.doctor?.id && (e.status === 'IN_SERVICE' || e.status === 'CALLED')) {
          if (!staff.has(id)) staff.set(id, new Set());
          staff.get(id)!.add(e.doctor.id);
        }
      }
      if (deptWaits.length) {
        dept.avgWaitMin = Math.round(deptWaits.reduce((s, n) => s + n, 0) / deptWaits.length);
        waits.push(...deptWaits);
      }
    }

    const departments = Array.from(byDept.values())
      .filter((d) => !departmentId || d.id === departmentId)
      .map((d) => ({ ...d, staffOnDuty: staff.get(d.id)?.size ?? 0, level: levelFor(d.waiting, d.avgWaitMin) }))
      .sort((a, b) => b.waiting - a.waiting || b.total - a.total);

    return {
      appointments,
      queues,
      departments,
      flow,
      hourly,
      avgWaitMin: waits.length ? Math.round(waits.reduce((s, n) => s + n, 0) / waits.length) : null,
    };
  }, [apptQuery.data, queueQuery.data, departmentId]);

  return {
    loading: apptQuery.isLoading || queueQuery.isLoading,
    error: apptQuery.isError && queueQuery.isError,
    refetch: () => {
      void apptQuery.refetch();
      void queueQuery.refetch();
    },
    ...snapshot,
  };
}
