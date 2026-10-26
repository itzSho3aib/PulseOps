import { apiFetch } from './client';
import type { Appointment, Paginated, QueueEntry } from '@/types/api';

export interface PatientRecord {
  id: string;
  user_id: string;
  name: string;
  email: string;
  phone?: string | null;
  gender?: string | null;
  date_of_birth?: string | null;
  insurance_provider?: string | null;
}

/** Opaque identity code. It deliberately contains no medical or contact data. */
export interface PatientBarcode {
  patient_name: string;
  patient_identifier: string;
  barcode_value: string;
  symbology: 'CODE128';
}

export interface BarcodeLookup {
  patient: Pick<PatientBarcode, 'patient_name' | 'patient_identifier'> & { name: string };
  appointment: Appointment;
  eligibility: 'ELIGIBLE' | 'ALREADY_CHECKED_IN' | 'CANCELLED' | 'NOT_ELIGIBLE';
  can_check_in: boolean;
}

export interface BarcodeCheckInResult {
  appointment: { id: string; status: string };
  queue_entry: QueueEntry;
}

export const patientsApi = {
  search(query?: string): Promise<Paginated<PatientRecord>> {
    return apiFetch<Paginated<PatientRecord>>('/patients', {
      query: { search: query || undefined, page_size: 50 },
    });
  },
  create(data: { name: string; phone?: string; email?: string }): Promise<PatientRecord> {
    return apiFetch<PatientRecord>('/patients', {
      method: 'POST',
      body: data,
    });
  },
  myBarcode(): Promise<PatientBarcode> {
    return apiFetch<PatientBarcode>('/patients/me/barcode');
  },
  lookupBarcode(barcode: string): Promise<BarcodeLookup> {
    return apiFetch<BarcodeLookup>('/patients/barcode/lookup', {
      method: 'POST',
      body: { barcode },
    });
  },
  barcodeCheckIn(payload: { barcode: string; appointment_id: string; force?: boolean }): Promise<BarcodeCheckInResult> {
    return apiFetch<BarcodeCheckInResult>('/patients/barcode/check-in', {
      method: 'POST',
      body: payload,
    });
  },
};
