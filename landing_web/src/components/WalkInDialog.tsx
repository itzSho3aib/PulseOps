import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { departmentsApi } from '@/api/departments';
import { doctorsApi } from '@/api/doctors';
import { queuesApi } from '@/api/queues';
import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { Input, Select } from '@/components/ui/Input';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { formatDate, localizeDepartment, localizeDoctorFullName } from '@/i18n/helpers';
import { useToast } from '@/components/ui/Toast';
import type { Queue } from '@/types/api';

export interface WalkInDialogProps {
  open: boolean;
  onClose: () => void;
  onCreated?: (queue: Queue) => void;
}

/** Walk-in registration dialog: creates a queue entry (POST /queues/walk-in). */
export function WalkInDialog({ open, onClose, onCreated }: WalkInDialogProps) {
  const { activeHospital } = useAuth();
  const t = useT();
  const { lang } = useLang();
  const toast = useToast();
  const queryClient = useQueryClient();

  const hospitalId = activeHospital?.id ?? '';
  const [departmentId, setDepartmentId] = useState('');
  const [doctorId, setDoctorId] = useState('');
  const [fullName, setFullName] = useState('');
  const [phone, setPhone] = useState('');
  const [dateOfBirth, setDateOfBirth] = useState('');
  const [gender, setGender] = useState('');
  const [error, setError] = useState<string | null>(null);

  const departmentsQuery = useQuery({
    queryKey: ['departments', hospitalId],
    queryFn: () => departmentsApi.list(hospitalId),
    enabled: open && Boolean(hospitalId),
  });

  const doctorsQuery = useQuery({
    queryKey: ['doctors', 'walkin', hospitalId, departmentId],
    queryFn: () => doctorsApi.list({ hospital_id: hospitalId, department_id: departmentId, page_size: 50 }),
    enabled: open && Boolean(hospitalId) && Boolean(departmentId),
  });

  const mutation = useMutation({
    mutationFn: () =>
      queuesApi.walkIn({
        department_id: departmentId,
        doctor_id: doctorId || undefined,
        patient: {
          full_name: fullName.trim(),
          phone: phone.trim(),
          date_of_birth: dateOfBirth || undefined,
          gender: gender || undefined,
        },
      }),
    onSuccess: (queue) => {
      void queryClient.invalidateQueries({ queryKey: ['queues'] });
      toast.success(t('reception.walkInAdded'), `${queue.department ? localizeDepartment(queue.department.name, t) : t('common.department')} · ${formatDate(queue.date, lang)}`);
      setFullName('');
      setPhone('');
      setDateOfBirth('');
      setGender('');
      onCreated?.(queue);
      onClose();
    },
    onError: (e) => setError(e instanceof Error ? e.message : t('reception.walkInFailed')),
  });

  const canSubmit = departmentId && fullName.trim().length >= 2 && phone.trim().length >= 5;

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={t('reception.registerWalkIn')}
      description={t('reception.walkInDescription')}
      footer={
        <>
          <Button variant="secondary" onClick={onClose} disabled={mutation.isPending}>
            {t('common.cancel')}
          </Button>
          <Button
            onClick={() => {
              setError(null);
              mutation.mutate();
            }}
            loading={mutation.isPending}
            disabled={!canSubmit}
          >
            {t('reception.addToQueue')}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        <Select
          label={t('common.department')}
          required
          value={departmentId}
          onChange={(e) => {
            setDepartmentId(e.target.value);
            setDoctorId('');
          }}
          placeholder={t('reception.selectDepartment')}
        >
          {(departmentsQuery.data ?? []).map((d) => (
            <option key={d.id} value={d.id}>
              {localizeDepartment(d.name, t)}
            </option>
          ))}
        </Select>

        <Select
          label={t('reception.doctorOptional')}
          value={doctorId}
          onChange={(e) => setDoctorId(e.target.value)}
          placeholder={t('reception.anyDoctor')}
          disabled={!departmentId}
        >
          {(doctorsQuery.data?.items ?? []).filter((d) => d.is_active).map((d) => (
            <option key={d.id} value={d.id}>
              {localizeDoctorFullName(d.title, d.name, lang)}
            </option>
          ))}
        </Select>

        <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-900/60 p-4">
          <p className="mb-3 text-xs font-semibold uppercase tracking-wide text-slate-500 dark:text-slate-400">{t('reception.newPatient')}</p>
          <div className="space-y-3">
            <Input label={t('common.fullName')} required value={fullName} onChange={(e) => setFullName(e.target.value)} autoComplete="name" dir="auto" />
            <Input label={t('common.phone')} required value={phone} onChange={(e) => setPhone(e.target.value)} type="tel" autoComplete="tel" inputMode="tel" />
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <Input label={t('common.dateOfBirth')} type="date" value={dateOfBirth} onChange={(e) => setDateOfBirth(e.target.value)} />
              <Select label={t('common.gender')} value={gender} onChange={(e) => setGender(e.target.value)} placeholder="—">
                <option value="female">{t('common.female')}</option>
                <option value="male">{t('common.male')}</option>
                <option value="other">{t('common.other')}</option>
              </Select>
            </div>
          </div>
        </div>

        {error && <p role="alert" className="text-xs text-red-600 dark:text-red-400">{error}</p>}
      </div>
    </Dialog>
  );
}
