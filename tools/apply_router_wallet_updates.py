import re

# 1. Update app_router.dart
router_path = 'lib/core/router/app_router.dart'
with open(router_path, 'r', encoding='utf-8') as f:
    router_code = f.read()

old_router_block = """          GoRoute(
            path: '/payment',
            pageBuilder: (context, state) {
              final extra = state.extra;
              AppointmentModel? appt;
              double? amount;
              if (extra is AppointmentModel) {
                appt = extra;
              } else if (extra is Map<String, dynamic>) {
                appt = extra['appointment'] as AppointmentModel?;
                amount = (extra['amount'] as num?)?.toDouble();
              }
              return NoTransitionPage(
                key: state.pageKey,
                child: WalletScreen(
                  appointment: appt,
                  initialAmount: amount,
                ),
              );
            },
          ),"""

new_router_block = """          GoRoute(
            path: '/payment',
            pageBuilder: (context, state) {
              final extra = state.extra;
              AppointmentModel? appt;
              double? amount;
              int? method;
              if (extra is AppointmentModel) {
                appt = extra;
              } else if (extra is Map<String, dynamic>) {
                appt = extra['appointment'] as AppointmentModel?;
                amount = (extra['amount'] as num?)?.toDouble();
                method = extra['method'] as int?;
              }
              return NoTransitionPage(
                key: state.pageKey,
                child: WalletScreen(
                  appointment: appt,
                  initialAmount: amount,
                  initialMethodKey: method,
                ),
              );
            },
          ),"""

router_code = router_code.replace(old_router_block.replace('\r\n', '\n'), new_router_block.replace('\r\n', '\n'))
router_code = router_code.replace(old_router_block, new_router_block)
with open(router_path, 'w', encoding='utf-8') as f:
    f.write(router_code)
print('Updated app_router.dart')

# 2. Update wallet_screen.dart to support initialMethodKey
wallet_path = 'lib/features/engagement/screens/wallet_screen.dart'
with open(wallet_path, 'r', encoding='utf-8') as f:
    wallet_code = f.read()

old_wallet_class = """class WalletScreen extends ConsumerStatefulWidget {
  final AppointmentModel? appointment;
  final double? initialAmount;

  const WalletScreen({
    super.key,
    this.appointment,
    this.initialAmount,
  });"""

new_wallet_class = """class WalletScreen extends ConsumerStatefulWidget {
  final AppointmentModel? appointment;
  final double? initialAmount;
  final int? initialMethodKey;

  const WalletScreen({
    super.key,
    this.appointment,
    this.initialAmount,
    this.initialMethodKey,
  });"""

wallet_code = wallet_code.replace(old_wallet_class.replace('\r\n', '\n'), new_wallet_class.replace('\r\n', '\n'))
wallet_code = wallet_code.replace(old_wallet_class, new_wallet_class)

old_init = """    if (widget.appointment != null) {
      _amount = widget.initialAmount ??
          widget.appointment!.paymentAmount ??
          widget.appointment!.fee;
      if (_amount <= 0) _amount = 250.0;
      _selectedMethodKey = 1;
    } else {
      _amount = widget.initialAmount ?? 250.0;
      _selectedMethodKey = 1; // Card by default
    }"""

new_init = """    if (widget.appointment != null) {
      _amount = widget.initialAmount ??
          widget.appointment!.paymentAmount ??
          widget.appointment!.fee;
      if (_amount <= 0) _amount = 250.0;
      _selectedMethodKey = widget.initialMethodKey ?? 1;
    } else {
      _amount = widget.initialAmount ?? 250.0;
      _selectedMethodKey = widget.initialMethodKey ?? 1; // Card by default
    }"""

wallet_code = wallet_code.replace(old_init.replace('\r\n', '\n'), new_init.replace('\r\n', '\n'))
wallet_code = wallet_code.replace(old_init, new_init)

with open(wallet_path, 'w', encoding='utf-8') as f:
    f.write(wallet_code)
print('Updated wallet_screen.dart')
