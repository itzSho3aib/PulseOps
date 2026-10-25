import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';

class PaymobDemoResult {
  final bool paid;
  final String channel;

  const PaymobDemoResult({required this.paid, required this.channel});
}

Future<PaymobDemoResult?> showPaymobDemoSheet(
  BuildContext context, {
  required bool isAr,
  required double amountEgp,
  required String title,
  required String subtitle,
  bool hasStaffDiscount = false,
  String? checkoutUrl,
}) {
  return showModalBottomSheet<PaymobDemoResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PaymobDemoSheet(
      isAr: isAr,
      amountEgp: amountEgp,
      title: title,
      subtitle: subtitle,
      hasStaffDiscount: hasStaffDiscount,
      checkoutUrl: checkoutUrl,
    ),
  );
}

class _PaymobDemoSheet extends StatefulWidget {
  final bool isAr;
  final double amountEgp;
  final String title;
  final String subtitle;
  final bool hasStaffDiscount;
  final String? checkoutUrl;

  const _PaymobDemoSheet({
    required this.isAr,
    required this.amountEgp,
    required this.title,
    required this.subtitle,
    this.hasStaffDiscount = false,
    this.checkoutUrl,
  });

  @override
  State<_PaymobDemoSheet> createState() => _PaymobDemoSheetState();
}

class _PaymobDemoSheetState extends State<_PaymobDemoSheet> {
  String _channel = 'MEEZA';
  bool _processing = false;

  final _cardCtrl = TextEditingController(text: '5123 4567 8901 2346');
  final _expCtrl = TextEditingController(text: '12/28');
  final _cvvCtrl = TextEditingController(text: '123');
  final _walletCtrl = TextEditingController(text: '01010101010');
  final _instapayCtrl = TextEditingController(text: 'pulseops.hospital@instapay');

  @override
  void dispose() {
    _cardCtrl.dispose();
    _expCtrl.dispose();
    _cvvCtrl.dispose();
    _walletCtrl.dispose();
    _instapayCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _processing = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    Navigator.of(context).pop(PaymobDemoResult(paid: true, channel: _channel));
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkCard : Colors.white;
    final text = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.navyMid.withValues(alpha: 0.45),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.40),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.navyDeep, AppColors.navyMid],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      LucideIcons.shieldCheck,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr
                              ? 'بوابة الدفع المصرية • Paymob Accept'
                              : 'Paymob Egypt Payment Gateway',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: text,
                          ),
                        ),
                        Text(
                          isAr
                              ? 'بوابة الدفع الإلكتروني الآمنة (Paymob Gateway)'
                              : 'Paymob Secure Payment Gateway',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emerald.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: AppColors.emerald.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Text(
                      'SECURE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: AppColors.emerald,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: isDark ? 0.30 : 0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.navyMid.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle,
                            style: TextStyle(fontSize: 11, color: muted),
                          ),
                          if (widget.hasStaffDiscount) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.emerald.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isAr
                                    ? 'تم تطبيق خصم الكادر الطبي والإداري 50%'
                                    : '50% Staff & Management Discount Applied',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${widget.amountEgp.toStringAsFixed(0)} ${isAr ? 'ج.م' : 'EGP'}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: isDark
                                ? AppColors.electricCyan
                                : AppColors.navy,
                          ),
                        ),
                        Text(
                          isAr ? 'شامل الضريبة' : 'VAT included',
                          style: TextStyle(fontSize: 9.5, color: muted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isAr ? 'اختر وسيلة الدفع المصرية:' : 'Choose Egyptian payment method:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: text,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _methodChip(
                    id: 'MEEZA',
                    icon: LucideIcons.creditCard,
                    label: isAr ? 'بطاقة ميزة / بنكية' : 'Meeza / Bank Card',
                  ),
                  _methodChip(
                    id: 'VODAFONE_CASH',
                    icon: LucideIcons.smartphone,
                    label: isAr ? 'فودافون كاش / محفظة' : 'Vodafone Cash',
                  ),
                  _methodChip(
                    id: 'INSTAPAY',
                    icon: LucideIcons.zap,
                    label: isAr ? 'إنستا باي (InstaPay)' : 'InstaPay Egypt',
                  ),
                  _methodChip(
                    id: 'FAWRY',
                    icon: LucideIcons.qrCode,
                    label: isAr ? 'كود فوري (Fawry)' : 'Fawry Pay',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_channel == 'MEEZA') ...[
                TextField(
                  controller: _cardCtrl,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'رقم بطاقة الاختبار (Paymob Test Card)'
                        : 'Paymob Test Card Number',
                    prefixIcon: const Icon(LucideIcons.creditCard, size: 17),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _expCtrl,
                        decoration: InputDecoration(
                          labelText: isAr ? 'تاريخ الانتهاء' : 'Expiry',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _cvvCtrl,
                        decoration: const InputDecoration(
                          labelText: 'CVV',
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ] else if (_channel == 'VODAFONE_CASH') ...[
                TextField(
                  controller: _walletCtrl,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'رقم المحفظة الإلكترونية (فودافون / اتصالات / WE / أورنج)'
                        : 'Mobile Wallet Number',
                    prefixIcon: const Icon(LucideIcons.smartphone, size: 17),
                    isDense: true,
                  ),
                ),
              ] else if (_channel == 'INSTAPAY') ...[
                TextField(
                  controller: _instapayCtrl,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'عنوان الدفع اللحظي (IPA)'
                        : 'InstaPay Address (IPA)',
                    prefixIcon: const Icon(LucideIcons.zap, size: 17),
                    isDense: true,
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.qrCode,
                        color: AppColors.amber,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isAr
                              ? 'كود فوري: 984-210-445 • اضغط تأكيد لإتمام السداد الفوري.'
                              : 'Fawry Code: 984-210-445 • Tap confirm to complete payment.',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _processing ? null : _submit,
                icon: _processing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(LucideIcons.checkCircle2, size: 18),
                label: Text(
                  isAr
                      ? 'تأكيد الدفع الآن (${widget.amountEgp.toStringAsFixed(0)} ج.م)'
                      : 'Confirm Payment (${widget.amountEgp.toStringAsFixed(0)} EGP)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (widget.checkoutUrl != null &&
                  widget.checkoutUrl!.isNotEmpty) ...[
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () {
                    final uri = Uri.tryParse(widget.checkoutUrl!);
                    if (uri != null) {
                      launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  icon: const Icon(LucideIcons.externalLink, size: 14),
                  label: Text(
                    isAr
                        ? 'أو فتح صفحة Paymob الكاملة في المتصفح'
                        : 'Or open full Paymob checkout page in browser',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _methodChip({
    required String id,
    required IconData icon,
    required String label,
  }) {
    final selected = _channel == id;
    return ChoiceChip(
      selected: selected,
      avatar: Icon(
        icon,
        size: 15,
        color: selected ? Colors.white : AppColors.electricCyan,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: selected ? Colors.white : null,
        ),
      ),
      selectedColor: AppColors.navy,
      onSelected: (_) => setState(() => _channel = id),
    );
  }
}
