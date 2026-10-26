/**
 * Hand-written API types for PulseOps.
 * Shapes follow docs/API.md and the backend pydantic schemas exactly.
 */

// ---------- Enums ----------
export const ROLES = [
  'PATIENT',
  'DOCTOR',
  'RECEPTIONIST',
  'NURSE',
  'DEPARTMENT_MANAGER',
  'HOSPITAL_ADMIN',
  'SYSTEM_ADMIN',
] as const;
export type Role = (typeof ROLES)[number];

export const APPOINTMENT_STATUSES = [
  'BOOKED',
  'CONFIRMED',
  'ARRIVED',
  'WAITING',
  'IN_CONSULTATION',
  'COMPLETED',
  'CANCELLED',
  'NO_SHOW',
  'RESCHEDULED',
] as const;
export type AppointmentStatus = (typeof APPOINTMENT_STATUSES)[number];

export type BookingSource = 'WEB' | 'MOBILE' | 'AI' | 'RECEPTION';

export const DOCUMENT_TYPES = [
  'RULES',
  'INSURANCE',
  'VISIT_INSTRUCTIONS',
  'DEPARTMENTS',
  'REQUIRED_DOCUMENTS',
  'CANCELLATION_POLICY',
  'EMERGENCY_POLICY',
  'OTHER',
] as const;
export type DocumentType = (typeof DOCUMENT_TYPES)[number];

export const RECOMMENDATION_STATUSES = [
  'PENDING',
  'APPROVED',
  'REJECTED',
  'EXECUTED',
  'DISMISSED',
] as const;
export type RecommendationStatus = (typeof RECOMMENDATION_STATUSES)[number];

export type QueueEntryStatus = 'WAITING' | 'CALLED' | 'IN_SERVICE' | 'DONE' | 'SKIPPED';
export type RagDocumentStatus = 'PENDING' | 'PROCESSING' | 'READY' | 'FAILED';
export type TimeOffType = 'VACATION' | 'BLOCKED';

// ---------- Envelope / pagination ----------
export interface Paginated<T> {
  items: T[];
  total: number;
  page: number;
  page_size: number;
}

// ---------- Auth ----------
export interface User {
  id: string;
  email: string;
  full_name: string;
  phone: string | null;
  is_active: boolean;
}

export interface Tokens {
  access_token: string;
  refresh_token: string;
  token_type: string;
  expires_in: number;
}

export interface HospitalBrief {
  id: string;
  name: string;
  code: string;
  city: string | null;
}

export interface DoctorProfileRef {
  id: string;
  department_id: string;
}

export interface PatientProfileRef {
  id: string;
}

export interface MeResponse {
  user: User;
  roles: Role[];
  permissions: string[];
  active_hospital: HospitalBrief | null;
  doctor_profile: DoctorProfileRef | null;
  hospitals?: HospitalBrief[];
  patient_profile: PatientProfileRef | null;
  managed_department_id: string | null;
}

export interface LoginResponse {
  user: User;
  active_hospital: HospitalBrief | null;
  hospitals: HospitalBrief[];
  roles: Role[];
  tokens: Tokens;
  managed_department_id?: string | null;
}

export interface RegisterResponse {
  user: User;
  tokens: Tokens;
  requires_verification?: boolean;
  step?: 'EMAIL_VERIFICATION' | 'PHONE_VERIFICATION';
  dev_code?: string;
  message?: string;
  phone_masked?: string;
  email_masked?: string;
}

export interface VerifyEmailResponse {
  email_verified: boolean;
  phone_verification_required?: boolean;
  phone_masked?: string;
  email_masked?: string;
  message?: string;
  user?: User;
  tokens?: Tokens;
  roles?: Role[];
  active_hospital?: HospitalBrief | null;
  hospitals?: HospitalBrief[];
}

// ---------- Hospitals ----------
export interface HospitalSettings {
  emergency_contact_phone?: string | null;
  reminder_hours: number;
  checkin_window_minutes: number;
  walkin_enabled: boolean;
}

export interface Hospital {
  id: string;
  name: string;
  code: string;
  address: string | null;
  city: string | null;
  country: string | null;
  phone: string | null;
  email: string | null;
  timezone: string;
  is_active: boolean;
  settings: Partial<HospitalSettings>;
  departments?: DepartmentBrief[] | null;
}

export interface DepartmentBrief {
  id: string;
  name: string;
  code: string;
}

export interface HospitalCreatePayload {
  name: string;
  code: string;
  address?: string | null;
  city?: string | null;
  country?: string | null;
  phone?: string | null;
  email?: string | null;
  timezone?: string;
  settings?: Partial<HospitalSettings>;
}

export interface HospitalUpdatePayload {
  name?: string;
  address?: string | null;
  city?: string | null;
  country?: string | null;
  phone?: string | null;
  email?: string | null;
  timezone?: string;
  is_active?: boolean;
  settings?: Partial<HospitalSettings>;
}

// ---------- Users ----------
export type StaffRole = Exclude<Role, 'PATIENT'> | Role;

export interface StaffUser {
  id: string;
  email: string;
  full_name: string;
  phone: string | null;
  is_active: boolean;
  role: Role | null;
  department_id: string | null;
  hospital_id: string | null;
}

export interface StaffCreatePayload {
  email: string;
  password: string;
  full_name: string;
  phone?: string | null;
  role: Role;
  department_id?: string | null;
}

export interface StaffUpdatePayload {
  full_name?: string;
  phone?: string | null;
  is_active?: boolean;
  role?: Role;
  department_id?: string | null;
}

export interface UserRegisterPayload {
  email: string;
  password: string;
  full_name: string;
  phone?: string | null;
  date_of_birth?: string | null;
  gender?: string | null;
}

// ---------- Departments / Clinics ----------
export interface Department {
  id: string;
  hospital_id: string;
  name: string;
  code: string;
  description: string | null;
  location: string | null;
  is_active: boolean;
}

export interface DepartmentPayload {
  hospital_id: string;
  name: string;
  code: string;
  description?: string | null;
  location?: string | null;
}

export interface Clinic {
  id: string;
  hospital_id: string;
  department_id: string;
  name: string;
  room_number: string | null;
  capacity: number | null;
  is_active: boolean;
  department: { id: string; name: string } | null;
}

export interface ClinicPayload {
  hospital_id: string;
  department_id: string;
  name: string;
  room_number?: string | null;
  capacity?: number | null;
}

// ---------- Doctors ----------
export interface Doctor {
  id: string;
  hospital_id: string;
  department: { id: string; name: string } | null;
  name: string;
  title: string;
  license_number: string;
  consultation_minutes: number;
  bio: string | null;
  is_active: boolean;
  next_availability?: Array<{ date: string; slots: number }> | null;
}

export interface DoctorCreatePayload {
  hospital_id: string;
  department_id: string;
  user: { email: string; password: string; full_name: string; phone?: string | null };
  title: string;
  license_number: string;
  consultation_minutes: number;
  bio?: string | null;
}

export interface DoctorUpdatePayload {
  title?: string;
  consultation_minutes?: number;
  bio?: string | null;
  is_active?: boolean;
  department_id?: string;
}

// ---------- Schedules ----------
export interface ScheduleBreak {
  id: string;
  schedule_id: string;
  start_time: string;
  end_time: string;
  reason: string | null;
}

export interface Schedule {
  id: string;
  doctor_id: string;
  clinic_id: string | null;
  weekday: number | null; // 0 = Monday
  specific_date: string | null;
  start_time: string;
  end_time: string;
  slot_minutes: number;
  max_daily_appointments: number | null;
  is_active: boolean;
  breaks: ScheduleBreak[];
}

export interface SchedulePayload {
  doctor_id: string;
  clinic_id?: string | null;
  weekday?: number | null;
  specific_date?: string | null;
  start_time: string;
  end_time: string;
  slot_minutes: number;
  max_daily_appointments?: number | null;
}

export interface ScheduleUpdatePayload {
  clinic_id?: string | null;
  start_time?: string;
  end_time?: string;
  slot_minutes?: number;
  max_daily_appointments?: number | null;
  is_active?: boolean;
}

export interface TimeOff {
  id: string;
  doctor_id: string;
  date_from: string;
  date_to: string;
  type: TimeOffType;
  reason: string | null;
}

export interface TimeOffPayload {
  date_from: string;
  date_to: string;
  type: TimeOffType;
  reason?: string | null;
}

export interface Slot {
  start: string;
  end: string;
  available: boolean;
}

export interface AvailableSlots {
  doctor_id: string;
  date: string;
  slots: Slot[];
}

// ---------- Appointments ----------
export interface AppointmentPatientBrief {
  id: string;
  name: string;
  phone: string | null;
  date_of_birth?: string | null;
  gender?: string | null;
}

export interface AppointmentDoctorBrief {
  id: string;
  name: string;
  title?: string | null;
  department_id?: string | null;
  department_name?: string | null;
}

export interface StatusHistoryEntry {
  id: string;
  from_status: string | null;
  to_status: string;
  note: string | null;
  created_at: string;
}

export interface Appointment {
  id: string;
  hospital_id: string;
  hospital: { id: string; name: string; code: string; city?: string | null } | null;
  patient: AppointmentPatientBrief | null;
  doctor: AppointmentDoctorBrief | null;
  department: { id: string; name: string } | null;
  clinic: { id: string; name: string } | null;
  date: string;
  start_time: string;
  end_time: string;
  status: AppointmentStatus;
  booking_source: BookingSource;
  no_show: boolean;
  arrival_time: string | null;
  consultation_start: string | null;
  consultation_end: string | null;
  cancellation_reason: string | null;
  rescheduled_from_id: string | null;
  superseded_by_id: string | null;
  created_at: string | null;
  history?: StatusHistoryEntry[] | null;
  no_show_probability?: number | null;
}

export interface AppointmentCreatePayload {
  doctor_id: string;
  date: string;
  start_time: string;
  patient_id?: string | null;
  booking_source?: BookingSource;
}

export interface AppointmentListParams {
  status?: AppointmentStatus | AppointmentStatus[];
  date?: string;
  date_from?: string;
  date_to?: string;
  patient_id?: string;
  doctor_id?: string;
  department_id?: string;
  mine?: boolean;
  page?: number;
  page_size?: number;
}

// ---------- Queues ----------
export interface QueueEntry {
  id: string;
  ticket_number: number;
  position: number;
  status: QueueEntryStatus;
  entry_type: string;
  patient: { id: string; name: string } | null;
  appointment_id: string | null;
  arrival_time: string;
  called_time: string | null;
  service_start: string | null;
  service_end: string | null;
  estimated_wait_minutes: number | null;
  people_ahead?: number | null;
  avg_service_minutes?: number | null;
  doctor: { id: string; name?: string } | null;
  department?: { id: string; name: string } | null;
  date?: string | null;

  // Dedicated separation of appointment time, countdown, and actual clinic wait
  appointment_date?: string | null;
  appointment_time?: string | null;
  appointment_end_time?: string | null;
  time_until_appointment_minutes?: number | null;
  is_future_appointment?: boolean;
  queue_ahead_wait_minutes?: number | null;
  doctor_delay_minutes?: number;
  queue_state_label?: 'BEFORE_APPOINTMENT' | 'CALLED' | 'IN_CONSULTATION' | 'DOCTOR_DELAYED' | 'WAITING' | 'ESTIMATING' | string;
  can_enter_now?: boolean;
  estimated_wait_status?: 'ESTIMATED' | 'ESTIMATING' | 'READY' | 'IN_PROGRESS' | string;
  wait_explanation?: string | null;
  waiting_elapsed_minutes?: number;
}

export interface Queue {
  id: string;
  department: { id: string; name: string } | null;
  date: string;
  status: string;
  entries: QueueEntry[];
}

export interface WalkInPayload {
  department_id: string;
  doctor_id?: string | null;
  patient?: {
    full_name: string;
    phone: string;
    date_of_birth?: string | null;
    gender?: string | null;
  };
  patient_id?: string | null;
}

// ---------- Notifications ----------
export interface Notification {
  id: string;
  type: string;
  title: string;
  body: string;
  is_read: boolean;
  payload: Record<string, unknown> | null;
  created_at: string;
}

// ---------- AI Assistant ----------
export interface Conversation {
  id: string;
  hospital_id: string | null;
  title: string;
  status: string;
  created_at: string;
  last_message_at: string | null;
}

export interface ChatMessage {
  id: string;
  role: 'user' | 'assistant' | string;
  content: string;
  tool_name?: string | null;
  tool_payload?: Record<string, unknown> | null;
  citations?: Citation[] | null;
  safety_flag?: boolean;
  created_at: string;
}

export interface ToolCallInfo {
  tool_name: string;
  status: string;
}

export interface Citation {
  document_id: string;
  filename: string;
  page_number: number;
}

export interface EmergencyInfo {
  level: string;
  guidance: string;
  emergency_department: string | null;
  emergency_phone: string | null;
}

export interface PendingActionSummary {
  action?: string;
  appointment?: Record<string, unknown> | null;
  doctor_name?: string | null;
  department_name?: string | null;
  date?: string | null;
  start_time?: string | null;
  count?: number | null;
  description?: string | null;
  reason?: string | null;
}

export interface PendingAction {
  action_id: string;
  action: 'BOOK' | 'CANCEL' | 'CANCEL_ALL' | 'RESCHEDULE' | string;
  summary: PendingActionSummary;
  expires_at: string | null;
}

export interface SuggestedReply {
  label: string;
  text: string;
  icon?: string;
}

export interface ChatResponse {
  conversation_id: string;
  message: ChatMessage;
  tool_calls: ToolCallInfo[];
  citations: Citation[] | null;
  pending_action: PendingAction | null;
  emergency: EmergencyInfo | null;
  degraded: boolean;
  suggested_replies?: SuggestedReply[] | null;
}

export interface ActionConfirmResponse {
  appointment?: Appointment | null;
  cancelled_count?: number | null;
}

// ---------- RAG ----------
export interface RagDocument {
  id: string;
  filename: string;
  document_type: DocumentType;
  version: number;
  status: RagDocumentStatus;
  page_count: number | null;
  size_bytes: number;
  error: string | null;
  created_at: string;
}

export interface RagSearchResult {
  document_id: string;
  filename: string;
  page_number: number;
  chunk_index: number;
  score: number;
  content: string;
  injection_flagged: boolean;
}

export interface RagSearchResponse {
  hospital_id: string;
  results: RagSearchResult[];
  degraded: boolean;
  message: string | null;
}

// ---------- ML ----------
export interface NoShowFactor {
  feature: string;
  description: string;
  direction: string;
  impact: number;
}

export interface NoShowPrediction {
  appointment_id: string;
  probability: number;
  factors: NoShowFactor[];
  model_version: string;
  disclaimer: string;
}

export interface DemandHour {
  hour: number;
  expected_patients: number;
}

export interface DemandDay {
  date: string;
  hours: DemandHour[];
}

export interface DemandForecast {
  department_id: string | null;
  department_name: string | null;
  forecast: DemandDay[];
  method: string;
}

export interface ModelStatus {
  name: string;
  trained_at: string | null;
  version: string | null;
  metrics: Record<string, number> | null;
  trained_on_rows: number | null;
}

// ---------- Analytics ----------
export interface OverviewKPIs {
  date: string;
  total_appointments: number;
  by_status: Partial<Record<AppointmentStatus, number>>;
  active_queue_entries: number;
  avg_wait_minutes_today: number | null;
  no_show_rate_30d: number | null;
  upcoming_7d: number;
  per_department: Array<{ department_id?: string; department?: string; department_name?: string; name?: string; count: number }>;
}

export interface LoadPoint {
  date: string;
  department_id: string;
  department_name: string;
  count: number;
}

export interface WaitingTimeRow {
  department_id: string;
  department_name: string;
  avg_wait_minutes: number | null;
  avg_delay_minutes: number | null;
  avg_consultation_minutes: number | null;
  no_show_rate: number | null;
  appointments: number;
}

export interface UtilizationRow {
  doctor_id: string;
  doctor_name: string;
  department_name: string;
  booked_slots: number;
  capacity_slots: number;
  utilization: number | null;
}

export interface Bottleneck {
  department_id: string;
  department_name: string;
  metrics: Record<string, number>;
  findings: string[];
}

export interface BottleneckReport {
  generated_at: string;
  window_days: number;
  bottlenecks: Bottleneck[];
  all_departments: WaitingTimeRow[];
}

// ---------- Recommendations ----------
export interface Recommendation {
  id: string;
  hospital_id: string;
  department_id: string;
  department_name: string | null;
  type: string;
  title: string;
  description: string;
  rationale: Record<string, unknown> | null;
  proposed_action: { type?: string; params?: Record<string, unknown> } | null;
  status: RecommendationStatus;
  reviewed_by: string | null;
  reviewed_at: string | null;
  review_note: string | null;
  executed_at: string | null;
  created_at: string;
}

// ---------- Audit ----------
export interface AuditLog {
  id: string;
  user_id: string | null;
  user_email: string | null;
  hospital_id: string | null;
  action: string;
  resource_type: string | null;
  resource_id: string | null;
  ip_address: string | null;
  details: Record<string, unknown> | null;
  created_at: string;
}

export interface AiAuditLog {
  id: string;
  user_id: string | null;
  user_email: string | null;
  hospital_id: string | null;
  conversation_id: string | null;
  intent: string | null;
  safety_result: string | null;
  retrieved_documents: unknown[] | null;
  tool_requested: string | null;
  tool_arguments: Record<string, unknown> | null;
  tool_result: Record<string, unknown> | null;
  final_response: string | null;
  model: string | null;
  execution_status: string;
  latency_ms: number | null;
  created_at: string;
}

export interface AuditQuery {
  action?: string;
  user_id?: string;
  date_from?: string;
  date_to?: string;
  page?: number;
  page_size?: number;
}

export interface AiAuditQuery extends AuditQuery {
  tool?: string;
  status?: string;
}

// ---------- Automation ----------
export interface AutomationStatus {
  n8n_configured: boolean;
  webhook_url_set: boolean;
  smtp_configured: boolean;
  last_event_at: string | null;
  recent_failures: number;
  pending_events: number;
}

export interface AutomationEvent {
  id: string;
  event_type: string;
  hospital_id: string | null;
  payload: Record<string, unknown> | null;
  status: string;
  attempts: number;
  last_error: string | null;
  response_code: number | null;
  created_at: string;
  sent_at: string | null;
}

// ---------- Admin ----------
export interface SystemHealth {
  database: string;
  gemini_configured: boolean;
  n8n_configured: boolean;
  smtp_configured: boolean;
  websocket_clients: number;
  version: string;
  env: string;
}

export interface PlatformSettings {
  [key: string]: unknown;
}

// ---------- WebSocket events ----------
export type WsEvent =
  | { type: 'queue.updated'; hospital_id: string; data: { queue_id: string; department_id: string } }
  | { type: 'appointment.updated'; hospital_id: string; data: { appointment_id: string; status: string } }
  | { type: 'notification.created'; data: Notification }
  | { type: string; hospital_id?: string; data?: unknown };
