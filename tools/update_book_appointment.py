import re

path = 'lib/features/appointments/screens/book_appointment_screen.dart'
with open(path, 'r', encoding='utf-8') as f:
    code = f.read()

# 1. Add engagement_providers import
old_imp = "import '../../engagement/widgets/paymob_demo_sheet.dart';"
new_imp = "import '../../engagement/widgets/paymob_demo_sheet.dart';\nimport '../../engagement/providers/engagement_providers.dart';"
if "engagement_providers.dart" not in code:
    assert old_imp in code, 'old_imp not found'
    code = code.replace(old_imp, new_imp)

# 2. Update _paymentMethod initial default to 'WALLET' for patient/staff
# (if wallet has balance it's preferred, else falls through)
code = re.sub(
    r"String _paymentMethod = 'ONLINE';",
    "String _paymentMethod = 'WALLET';",
    code
)

# 3. Update _book method handling
old_book_logic = """    final wantsOnline =
        (isPatient || staffSelfBooking) &&
        _paymentMethod == 'ONLINE' &&
        state.onlinePaymentEnabled;

    setState(() => _booking = true);
    try {
      final appointment = await ref
          .read(appointmentsProvider.notifier)
          .bookNewAppointment(
            doctor: doctor,
            department: department,
            date: _selectedDate,
            timeSlot: _selectedSlot!,
            hospital: state.selectedHospital,
            patientId: (isPatient || staffSelfBooking)
                ? null
                : _selectedPatient?.id,
            paymentMethod: wantsOnline ? 'ONLINE' : 'RECEPTION',
          );
      if (!mounted) return;

      if (wantsOnline) {
        _pendingAppointmentId = appointment.id;
        await _startOnlineCheckout(
          appointment,
          doctor,
          department,
          (isPatient || staffSelfBooking) ? null : _selectedPatient,
          staffSelfBooking: staffSelfBooking,
        );
      } else {
        await _showConfirmation(
          appointment,
          doctor,
          department,
          (isPatient || staffSelfBooking) ? null : _selectedPatient,
          staffSelfBooking: staffSelfBooking,
        );
      }"""

new_book_logic = """    final rawFee = doctor.fee;
    final payableFee = staffSelfBooking ? (rawFee / 2) : rawFee;
    final wantsWallet = (isPatient || staffSelfBooking) && _paymentMethod == 'WALLET';
    final wantsCard = (isPatient || staffSelfBooking) && _paymentMethod == 'ONLINE' && state.onlinePaymentEnabled;
    final wantsEWallet = (isPatient || staffSelfBooking) && _paymentMethod == 'EWALLET' && state.onlinePaymentEnabled;

    if (wantsWallet) {
      final currentBal = ref.read(walletProvider).valueOrNull?.balance ?? 0.0;
      if (currentBal < payableFee) {
        final isAr = ref.read(isArabicProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'رصيد محفظتك (${_money(currentBal)} ج.م) غير كافٍ لسداد ${_money(payableFee)} ج.م. يرجى شحن المحفظة أو اختيار وسيلة دفع أخرى.'
                  : 'Insufficient wallet balance (${_money(currentBal)} EGP). Please top up or choose another method.',
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    setState(() => _booking = true);
    try {
      final appointment = await ref
          .read(appointmentsProvider.notifier)
          .bookNewAppointment(
            doctor: doctor,
            department: department,
            date: _selectedDate,
            timeSlot: _selectedSlot!,
            hospital: state.selectedHospital,
            patientId: (isPatient || staffSelfBooking)
                ? null
                : _selectedPatient?.id,
            paymentMethod: (wantsCard || wantsEWallet || wantsWallet) ? 'ONLINE' : 'RECEPTION',
          );
      if (!mounted) return;

      if (wantsWallet) {
        await ref
            .read(appointmentsProvider.notifier)
            .payAppointmentWithWallet(appointment.id);
        ref.invalidate(walletProvider);
        if (!mounted) return;
        final isAr = ref.read(isArabicProvider);
        await _showConfirmation(
          appointment,
          doctor,
          department,
          (isPatient || staffSelfBooking) ? null : _selectedPatient,
          staffSelfBooking: staffSelfBooking,
          paymentNoteAr: isAr ? 'تم السداد فورياً بنجاح وخصم ${_money(payableFee)} ج.م من رصيد محفظة التطبيق.' : null,
          paymentNoteEn: !isAr ? 'Paid instantly! ${_money(payableFee)} EGP deducted from your app wallet.' : null,
        );
      } else if (wantsCard || wantsEWallet) {
        _pendingAppointmentId = appointment.id;
        if (mounted) {
          context.push('/payment', extra: {
            'appointment': appointment,
            'amount': payableFee,
            'method': wantsEWallet ? 2 : 1, // 1: Card, 2: E-Wallets
          });
        }
      } else {
        await _showConfirmation(
          appointment,
          doctor,
          department,
          (isPatient || staffSelfBooking) ? null : _selectedPatient,
          staffSelfBooking: staffSelfBooking,
        );
      }"""

code = code.replace(old_book_logic.replace('\r\n', '\n'), new_book_logic.replace('\r\n', '\n'))
code = code.replace(old_book_logic, new_book_logic)

# 4. Update _paymentSection options
old_payment_section = """        if (isPatient || selfBooking) ...[
          _paymentOption(
            selected: _paymentMethod == 'ONLINE' && state.onlinePaymentEnabled,
            enabled: onlineEnabled,
            icon: LucideIcons.creditCard,
            title: isAr ? 'الدفع الإلكتروني بالبطاقة' : 'Pay online by card',
            subtitle: onlineEnabled
                ? (isAr
                      ? 'Visa • Mastercard • ميزة — تأكيد آمن وفوري للحجز'
                      : 'Visa • Mastercard • Meeza — secure instant confirmation')
                : (isAr
                      ? 'غير مفعّل على هذا الخادم — اختر الدفع عند الاستقبال'
                      : 'Not enabled on this server — choose pay at reception'),
            text: text,
            muted: muted,
            onTap: () => setState(() => _paymentMethod = 'ONLINE'),
          ),
          const SizedBox(height: 8),
        ],
        _paymentOption(
          selected: !(isPatient || selfBooking) ||
              _paymentMethod == 'RECEPTION' ||
              (_paymentMethod == 'ONLINE' && !state.onlinePaymentEnabled),
          enabled: true,
          icon: LucideIcons.building2,
          title: isAr ? 'الدفع عند الاستقبال' : 'Pay at reception',
          subtitle: isAr
              ? 'نقداً أو بالبطاقة عند وصولك للمستشفى'
              : 'Cash or card when you arrive at the hospital',
          text: text,
          muted: muted,
          onTap: () => setState(() => _paymentMethod = 'RECEPTION'),
        ),"""

new_payment_section = """        if (isPatient || selfBooking) ...[
          // 1. App Wallet Option
          Builder(builder: (ctx) {
            final walletAsync = ref.watch(walletProvider);
            final walletBal = walletAsync.valueOrNull?.balance ?? 0.0;
            final hasEnough = walletBal >= payableFee;
            return _paymentOption(
              selected: _paymentMethod == 'WALLET',
              enabled: true,
              icon: LucideIcons.wallet,
              title: isAr ? 'رصيد محفظة التطبيق' : 'App Wallet Balance',
              subtitle: hasEnough
                  ? (isAr
                        ? 'الرصيد المتاح: ${_money(walletBal)} ج.م — سداد فوري مباشر'
                        : 'Available: ${_money(walletBal)} EGP — instant payment')
                  : (isAr
                        ? 'الرصيد المتاح: ${_money(walletBal)} ج.م (غير كافٍ — يلزم شحن المحفظة)'
                        : 'Available: ${_money(walletBal)} EGP (Insufficient balance)'),
              text: text,
              muted: muted,
              onTap: () => setState(() => _paymentMethod = 'WALLET'),
            );
          }),
          const SizedBox(height: 8),

          // 2. Card Payment Option
          _paymentOption(
            selected: _paymentMethod == 'ONLINE' && state.onlinePaymentEnabled,
            enabled: onlineEnabled,
            icon: LucideIcons.creditCard,
            title: isAr ? 'الدفع بالبطاقة البنكية' : 'Credit / Debit Card',
            subtitle: onlineEnabled
                ? (isAr
                      ? 'Visa • Mastercard • ميزة — تأكيد آمن وفوري للحجز'
                      : 'Visa • Mastercard • Meeza — secure instant confirmation')
                : (isAr
                      ? 'غير مفعّل على هذا الخادم'
                      : 'Not enabled on this server'),
            text: text,
            muted: muted,
            onTap: () => setState(() => _paymentMethod = 'ONLINE'),
          ),
          const SizedBox(height: 8),

          // 3. E-Wallets Option
          _paymentOption(
            selected: _paymentMethod == 'EWALLET' && state.onlinePaymentEnabled,
            enabled: onlineEnabled,
            icon: LucideIcons.smartphone,
            title: isAr ? 'المحافظ الإلكترونية الذكية' : 'Smart E-Wallets',
            subtitle: onlineEnabled
                ? (isAr
                      ? 'فودافون كاش، أورنج، اتصالات، WE، CIB'
                      : 'Vodafone, Orange, Etisalat, WE, CIB')
                : (isAr
                      ? 'غير مفعّل على هذا الخادم'
                      : 'Not enabled on this server'),
            text: text,
            muted: muted,
            onTap: () => setState(() => _paymentMethod = 'EWALLET'),
          ),
          const SizedBox(height: 8),
        ],
        _paymentOption(
          selected: !(isPatient || selfBooking) ||
              _paymentMethod == 'RECEPTION' ||
              ((_paymentMethod == 'ONLINE' || _paymentMethod == 'EWALLET') && !state.onlinePaymentEnabled),
          enabled: true,
          icon: LucideIcons.building2,
          title: isAr ? 'الدفع عند الاستقبال' : 'Pay at reception',
          subtitle: isAr
              ? 'نقداً أو بالبطاقة عند وصولك للمستشفى'
              : 'Cash or card when you arrive at the hospital',
          text: text,
          muted: muted,
          onTap: () => setState(() => _paymentMethod = 'RECEPTION'),
        ),"""

code = code.replace(old_payment_section.replace('\r\n', '\n'), new_payment_section.replace('\r\n', '\n'))
code = code.replace(old_payment_section, new_payment_section)

with open(path, 'w', encoding='utf-8') as f:
    f.write(code)

print('book_appointment_screen.dart successfully updated!')
