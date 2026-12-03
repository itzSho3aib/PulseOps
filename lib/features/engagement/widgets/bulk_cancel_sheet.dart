import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import 'cancel_refund_choice_sheet.dart';

/// One appointment in the bulk-cancel list.
class BulkCancelItem {
  final String doctorName;
  final String? departmentName;
  final String whenLabel;
  final double paidAmount;
  const BulkCancelItem({
    required this.doctorName,
    this.departmentName,
    required this.whenLabel,
    this.paidAmount = 0,
  });
}

/// Confirm sheet for cancelling several appointments at once. Lists every
/// appointment, the combined paid amount and, when something was paid, the
/// refund destination. Returns null when dismissed.
Future<CancelRefundDecision?> showBulkCancelSheet(
  BuildContext context, {
  required bool isAr,
  required List<BulkCancelItem> items,
}) {
  return showModalBottomSheet<CancelRefundDecision>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _BulkCancelSheet(isAr: isAr, items: items),
  );
}

class _BulkCancelSheet extends StatefulWidget {
  final bool isAr;
  final List<BulkCancelItem> items;
  const _BulkCancelSheet({required this.isAr, required this.items});

  @override
  State<_BulkCancelSheet> createState() => _BulkCancelSheetState();
}

class _BulkCancelSheetState extends State<_BulkCancelSheet> {
  String _refundTo = 'WALLET';

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF071529) : Colors.white;
    final text = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final muted =
        isDark ? AppColors.textDarkSecondary : AppColors.textLightSecondary;
    final total = widget.items.fold<double>(0, (s, i) => s + i.paidAmount);
    final n = widget.items.length;
    final totalStr = total.toStringAsFixed(total == total.roundToDouble() ? 0 : 2);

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
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'إلغاء $n مواعيد؟' : 'Cancel $n appointments?',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800, color: text),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.34),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: n,
                  separatorBuilder: (_, __) => const Divider(height: 14),
                  itemBuilder: (_, i) {
                    final it = widget.items[i];
                    final sub = [
                      if ((it.departmentName ?? '').isNotEmpty)
                        it.departmentName!,
                      it.whenLabel,
                    ].join(' • ');
                    return Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(it.doctorName,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: text)),
                              Text(sub,
                                  style:
                                      TextStyle(fontSize: 12, color: muted)),
                            ],
                          ),
                        ),
                        if (it.paidAmount > 0)
                          Text(
                            isAr
                                ? '${it.paidAmount.toStringAsFixed(0)} ج.م'
                                : '${it.paidAmount.toStringAsFixed(0)} EGP',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, color: text),
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Text(
                total > 0
                    ? (isAr
                        ? 'إجمالي المبلغ المسدد: $totalStr ج.م'
                        : 'Total paid: $totalStr EGP')
                    : (isAr
                        ? 'لا توجد مبالغ مسددة، لا يوجد استرداد.'
                        : 'Nothing was paid, so there is no refund.'),
                style: TextStyle(fontWeight: FontWeight.w700, color: text),
              ),
              if (total > 0) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        selected: _refundTo == 'WALLET',
                        onSelected: (_) => setState(() => _refundTo = 'WALLET'),
                        avatar: const Icon(LucideIcons.wallet, size: 15),
                        label: Text(
                          isAr ? 'استرداد للمحفظة لحظياً' : 'Instant Wallet Refund',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        selected: _refundTo == 'BANK',
                        onSelected: (_) => setState(() => _refundTo = 'BANK'),
                        avatar: const Icon(LucideIcons.landmark, size: 15),
                        label: Text(
                          isAr ? 'استرداد للحساب البنكي' : 'Bank Account Refund',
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
                      onPressed: () => Navigator.pop(
                          context, const CancelRefundDecision(confirmed: false)),
                      child: Text(isAr ? 'الاحتفاظ بالحجوزات' : 'Keep Bookings'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.rose),
                      onPressed: () => Navigator.pop(context,
                          CancelRefundDecision(confirmed: true, refundTo: _refundTo)),
                      child: Text(isAr ? 'تأكيد الإلغاء' : 'Confirm Cancel'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
