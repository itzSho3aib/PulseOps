path = r"D:\pulseops-flutter\lib\features\queue\providers\queue_provider.dart"
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

# 1. Imports
if "import '../../notifications/providers/notifications_provider.dart';" not in text:
    text = "import 'package:intl/intl.dart';\nimport '../../notifications/providers/notifications_provider.dart';\n" + text

# 2. QueueNotifier class declaration
old_decl = """class QueueNotifier extends StateNotifier<QueueState> {
  Timer? _tickerTimer;
  Timer? _pollingTimer;

  QueueNotifier() : super(const QueueState()) {"""

new_decl = """class QueueNotifier extends StateNotifier<QueueState> {
  final Ref _ref;
  Timer? _tickerTimer;
  Timer? _pollingTimer;
  bool _approachingAlertSent = false;
  bool _turnAlertSent = false;

  QueueNotifier(this._ref) : super(const QueueState()) {"""

text = text.replace(old_decl, new_decl)

# 3. Provider declaration at bottom
old_prov = """final queueProvider = StateNotifierProvider<QueueNotifier, QueueState>((ref) {
  return QueueNotifier();
});"""

new_prov = """final queueProvider = StateNotifierProvider<QueueNotifier, QueueState>((ref) {
  return QueueNotifier(ref);
});"""

text = text.replace(old_prov, new_prov)

# 4. In _startCountdownTicker
old_ticker = """      if (diff.isNegative) {
        // Time has passed: if status is still notArrived, switch to waiting
        if (state.ticket!.status == QueueStatus.notArrived) {
          state = state.copyWith(
            remainingUntilAppointment: Duration.zero,
            ticket: state.ticket!.copyWith(status: QueueStatus.waiting),
          );
        } else {
          state = state.copyWith(remainingUntilAppointment: Duration.zero);
        }
      } else {
        state = state.copyWith(remainingUntilAppointment: diff);
      }"""

new_ticker = """      if (diff.isNegative) {
        // Time has passed: if status is still notArrived, switch to waiting
        if (state.ticket!.status == QueueStatus.notArrived) {
          state = state.copyWith(
            remainingUntilAppointment: Duration.zero,
            ticket: state.ticket!.copyWith(status: QueueStatus.waiting),
          );
        } else {
          state = state.copyWith(remainingUntilAppointment: Duration.zero);
        }
      } else {
        state = state.copyWith(remainingUntilAppointment: diff);
        // Automated approaching alert when 15 minutes or less remain
        if (diff.inMinutes <= 15 && diff.inMinutes > 0 && !_approachingAlertSent) {
          _approachingAlertSent = true;
          _ref.read(notificationsProvider.notifier).notifyAppointmentApproaching(
            doctorName: state.ticket!.doctorName,
            clinicRoom: state.ticket!.clinicRoom,
            minutesRemaining: diff.inMinutes,
          );
        }
      }"""

text = text.replace(old_ticker, new_ticker)

# 5. In callPatientTurn
old_call = """  // Call patient inside
  void callPatientTurn() {
    if (state.ticket == null) return;
    state = state.copyWith(
      ticket: state.ticket!.copyWith(
        status: QueueStatus.yourTurn,
        patientsAhead: 0,
        estimatedWaitMinutes: 0,
      ),
      lastUpdatedText: 'حان دورك الآن! توجه فوراً إلى عيادة 204',
    );
  }"""

new_call = """  // Call patient inside
  void callPatientTurn() {
    if (state.ticket == null) return;
    state = state.copyWith(
      ticket: state.ticket!.copyWith(
        status: QueueStatus.yourTurn,
        patientsAhead: 0,
        estimatedWaitMinutes: 0,
      ),
      lastUpdatedText: 'حان دورك الآن! توجه فوراً إلى عيادة 204',
    );
    _turnAlertSent = true;
    _ref.read(notificationsProvider.notifier).notifyPatientTurn(
      doctorName: state.ticket!.doctorName,
      clinicRoom: state.ticket!.clinicRoom,
      ticketNumber: state.ticket!.ticketNumber,
    );
  }"""

text = text.replace(old_call, new_call)

# 6. In setTicketFromAppointment
old_setticket = """    state = state.copyWith(
      ticket: newTicket,
      remainingUntilAppointment: remaining,
      lastUpdatedText: 'تم تأكيد الحجز وإصدار التذكرة الآن',
    );"""

new_setticket = """    _approachingAlertSent = false;
    _turnAlertSent = false;
    state = state.copyWith(
      ticket: newTicket,
      remainingUntilAppointment: remaining,
      lastUpdatedText: 'تم تأكيد الحجز وإصدار التذكرة الآن',
    );
    _ref.read(notificationsProvider.notifier).notifyAppointmentConfirmed(
      doctorName: newTicket.doctorName,
      department: newTicket.department,
      clinicRoom: newTicket.clinicRoom,
      timeFormatted: DateFormat('hh:mm a').format(scheduled),
      ticketNumber: newTicket.ticketNumber,
    );"""

text = text.replace(old_setticket, new_setticket)

with open(path, "w", encoding="utf-8") as f:
    f.write(text)

print("SUCCESS: queue_provider.dart fully wired with real notifications")
