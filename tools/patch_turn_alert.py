path = r"D:\pulseops-flutter\lib\features\queue\providers\queue_provider.dart"
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

target = """        if (state.ticket!.status == QueueStatus.notArrived) {
          state = state.copyWith(
            remainingUntilAppointment: Duration.zero,
            ticket: state.ticket!.copyWith(status: QueueStatus.waiting),
          );
        } else {
          state = state.copyWith(remainingUntilAppointment: Duration.zero);
        }"""

replacement = """        if (state.ticket!.status == QueueStatus.notArrived) {
          state = state.copyWith(
            remainingUntilAppointment: Duration.zero,
            ticket: state.ticket!.copyWith(status: QueueStatus.waiting),
          );
        } else {
          state = state.copyWith(remainingUntilAppointment: Duration.zero);
        }
        if (state.ticket!.status == QueueStatus.yourTurn && !_turnAlertSent) {
          _turnAlertSent = true;
          _ref.read(notificationsProvider.notifier).notifyPatientTurn(
            doctorName: state.ticket!.doctorName,
            clinicRoom: state.ticket!.clinicRoom,
            ticketNumber: state.ticket!.ticketNumber,
          );
        }"""

text = text.replace(target, replacement)
with open(path, "w", encoding="utf-8") as f:
    f.write(text)

print("SUCCESS: _turnAlertSent used in ticker")
