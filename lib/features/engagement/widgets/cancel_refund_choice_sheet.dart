import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';

class CancelRefundDecision {
  final bool confirmed;
  final String refundTo; // 'WALLET' or 'BANK'

  const CancelRefundDecision({
    required this.confirmed,
    this.refundTo = 'WALLET',
  });
}

/// Shows a modern sheet letting the patient choose how to receive their refund
/// when cancelling an appointment:
/// 1. Instant credit to the in-app Wallet ('WALLET')
/// 2. Return to the original Bank / Card account via Paymob ('BANK', takes 3-14 business days)
Future<CancelRefundDecision?> showCancelRefundChoiceSheet(
  BuildContext context, {
  required bool isAr,
  required String doctorName,
  required double paidAmount,
  required bool isPaid,
  String? departmentName,
}) {
  return showModalBottomSheet<CancelRefundDecision>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CancelRefundChoiceSheet(
      isAr: isAr,
      doctorName: doctorName,
      paidAmount: paidAmount,
      isPaid: isPaid,
      departmentName: departmentName,
    ),
  );
}

class _CancelRefundChoiceSheet extends StatefulWidget {
  final bool isAr;
  final String doctorName;
  final double paidAmount;
  final bool isPaid;
  final String? departmentName;

  const _CancelRefundChoiceSheet({
    required this.isAr,
    required this.doctorName,
    required this.paidAmount,
    required this.isPaid,
    this.departmentName,
  });

  @override
  State<_CancelRefundChoiceSheet> createState() =>
      _CancelRefundChoiceSheetState();
}

class _CancelRefundChoiceSheetState extends State<_CancelRefundChoiceSheet> {
  String _selectedRefundTo = 'WALLET';

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF071529) : Colors.white;
    final text = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final muted =
        isDark ? AppColors.textDarkSecondary : AppColors.textLightSecondary;
    final amountStr = widget.paidAmount > 0
        ? widget.paidAmount.toStringAsFixed(
            widget.paidAmount == widget.paidAmount.roundToDouble() ? 0 : 2,
          )
        : '150';

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 24, 12, 12),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: isDark
                ? AppColors.electricCyan.withValues(alpha: 0.25)
                : AppColors.lightBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: muted.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.teal, Color(0xFF0B8F8A)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        LucideIcons.rotateCcw,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.isPaid
                                ? (isAr
                                      ? 'إلغاء الحجز واختيار طريقة الاسترداد'
                                      : 'Cancel Booking & Choose Refund Method')
                                : (isAr
                                      ? 'تأكيد إلغاء الحجز'
                                      : 'Confirm Appointment Cancellation'),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: text,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            [
                              widget.doctorName,
                              if ((widget.departmentName ?? '').isNotEmpty)
                                widget.departmentName!,
                            ].join(' • '),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(null),
                      icon: Icon(LucideIcons.x, size: 18, color: muted),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (widget.isPaid) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.navy.withValues(alpha: isDark ? 0.45 : 0.08),
                          AppColors.electricCyan.withValues(alpha: 0.08),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.electricCyan.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.shieldCheck,
                          color: AppColors.emerald,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isAr
                                ? 'المبلغ القابل للاسترداد بالكامل بدون أي خصومات'
                                : 'Full refundable amount with zero deduction',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: text,
                            ),
                          ),
                        ),
                        Text(
                          isAr ? '$amountStr ج.م' : '$amountStr EGP',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.emerald,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isAr
                        ? 'أين ترغب في استرداد قيمة الحجز؟'
                        : 'Where would you like to receive your refund?',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _refundOptionCard(
                    value: 'WALLET',
                    selected: _selectedRefundTo == 'WALLET',
                    icon: LucideIcons.wallet,
                    accentColor: AppColors.emerald,
                    badgeText: isAr ? 'فوري • لحظياً ⚡' : 'INSTANT ⚡',
                    title: isAr
                        ? 'محفظة التطبيق (استرداد لحظي)'
                        : 'App Wallet (Instant Refund)',
                    subtitle: isAr
                        ? 'ترجع الفلوس إلى محفظة التطبيق في نفس اللحظة، ويمكنك استخدامها فوراً لحجز أي كشف أو استشارة أونلاين دون انتظار.'
                        : 'Funds are credited to your in-app wallet immediately and can be used right away for any booking or consultation.',
                    text: text,
                    muted: muted,
                    isDark: isDark,
                    onTap: () => setState(() => _selectedRefundTo = 'WALLET'),
                  ),
                  const SizedBox(height: 10),
                  _refundOptionCard(
                    value: 'BANK',
                    selected: _selectedRefundTo == 'BANK',
                    icon: LucideIcons.landmark,
                    accentColor: AppColors.electricCyan,
                    badgeText: isAr
                        ? 'حسب البنك (3–14 يوم عمل)'
                        : '3–14 Business Days',
                    title: isAr
                        ? 'الحساب البنكي / بطاقة الدفع (عبر Paymob)'
                        : 'Bank Account / Card (via Paymob)',
                    subtitle: isAr
                        ? 'يتم إرسال طلب استرداد المبلغ إلى البنك المصدر للبطاقة أو المحفظة البنكية، وتستغرق الإضافة من 3 إلى 14 يوم عمل حسب إجراءات البنك.'
                        : 'Refund is sent back to your issuing bank or card via Paymob and takes 3–14 business days depending on your bank.',
                    text: text,
                    muted: muted,
                    isDark: isDark,
                    onTap: () => setState(() => _selectedRefundTo = 'BANK'),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.navy.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.navy.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Text(
                      isAr
                          ? 'هل أنت متأكد من إلغاء موعد ${widget.doctorName}؟ في حال كان هناك أي مبلغ مسدد، يمكنك اختيار استرداده لحظياً على محفظة التطبيق أو إلى الحساب البنكي.'
                          : 'Are you sure you want to cancel the appointment with ${widget.doctorName}? If any amount was paid, you can choose to refund it instantly to your app wallet or back to your bank account.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: text,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          selected: _selectedRefundTo == 'WALLET',
                          onSelected: (_) =>
                              setState(() => _selectedRefundTo = 'WALLET'),
                          avatar: const Icon(LucideIcons.wallet, size: 15),
                          label: Text(
                            isAr
                                ? 'استرداد للمحفظة لحظياً'
                                : 'Instant Wallet Refund',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          selected: _selectedRefundTo == 'BANK',
                          onSelected: (_) =>
                              setState(() => _selectedRefundTo = 'BANK'),
                          avatar: const Icon(LucideIcons.landmark, size: 15),
                          label: Text(
                            isAr
                                ? 'استرداد للحساب البنكي'
                                : 'Bank Account Refund',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(null),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          isAr ? 'الاحتفاظ بالحجز' : 'Keep Booking',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.teal,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(
                          CancelRefundDecision(
                            confirmed: true,
                            refundTo: _selectedRefundTo,
                          ),
                        ),
                        icon: Icon(
                          _selectedRefundTo == 'WALLET'
                              ? LucideIcons.zap
                              : LucideIcons.landmark,
                          size: 16,
                          color: Colors.white,
                        ),
                        label: Text(
                          widget.isPaid
                              ? (_selectedRefundTo == 'WALLET'
                                    ? (isAr
                                          ? 'إلغاء واسترداد فوري للمحفظة'
                                          : 'Cancel & Refund Instantly to Wallet')
                                    : (isAr
                                          ? 'إلغاء واسترداد للحساب البنكي'
                                          : 'Cancel & Refund to Bank Account'))
                              : (isAr
                                    ? 'تأكيد إلغاء الموعد'
                                    : 'Confirm Cancellation'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _refundOptionCard({
    required String value,
    required bool selected,
    required IconData icon,
    required Color accentColor,
    required String badgeText,
    required String title,
    required String subtitle,
    required Color text,
    required Color muted,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? accentColor.withValues(alpha: isDark ? 0.16 : 0.08)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.03)
                    : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? accentColor
                : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accentColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: text,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: accentColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: muted,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? LucideIcons.checkCircle2 : LucideIcons.circle,
              color: selected ? accentColor : muted.withValues(alpha: 0.45),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
