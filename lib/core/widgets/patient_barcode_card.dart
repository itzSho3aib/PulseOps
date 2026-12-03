import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../constants/app_colors.dart';
import '../../features/patient_identity/models/patient_barcode.dart';
import '../../features/patient_identity/providers/patient_identity_provider.dart';

class PatientBarcodeCard extends ConsumerWidget {
  final bool isAr;

  const PatientBarcodeCard({super.key, required this.isAr});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final barcode = ref.watch(patientBarcodeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 35 : 12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: barcode.when(
        loading: () => const SizedBox(
          height: 62,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        error: (err, stack) => Row(
          children: [
            const Icon(LucideIcons.wifiOff, color: AppColors.slate400),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isAr
                    ? 'تعذر تحميل بطاقة الحضور.'
                    : 'Could not load your arrival pass.',
                style: const TextStyle(fontSize: 12),
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(patientBarcodeProvider),
              child: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
            ),
          ],
        ),
        data: (value) => Row(
          children: [
            Container(
              width: 58,
              height: 58,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.teal.withAlpha(45)),
              ),
              child: BarcodeWidget(
                barcode: Barcode.qrCode(),
                data: value.barcodeValue,
                drawText: false,
                width: 50,
                height: 50,
                errorBuilder: (context, error) => const Icon(
                  LucideIcons.qrCode,
                  color: AppColors.teal,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'بطاقة الحضور الذكية' : 'Smart arrival pass',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isAr
                        ? 'رمز QR شخصي آمن لتسجيل الحضور.'
                        : 'Secure personal QR pass for reception.',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: isAr ? 'عرض رمز QR' : 'Show QR pass',
              onPressed: () => _showQr(context, value),
              icon: const Icon(LucideIcons.maximize2, color: AppColors.teal),
            ),
          ],
        ),
      ),
    );
  }

  void _showQr(BuildContext context, PatientBarcode value) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isAr ? 'بطاقة الحضور' : 'Arrival pass',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value.patientName,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(18),
                child: Center(
                  child: BarcodeWidget(
                    barcode: Barcode.qrCode(),
                    data: value.barcodeValue,
                    drawText: false,
                    width: 210,
                    height: 210,
                    errorBuilder: (context, error) => const SizedBox(
                      width: 210,
                      height: 210,
                      child: Center(child: Text('تعذر رسم رمز QR')),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                value.patientIdentifier,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isAr
                    ? 'اعرض الرمز عند الاستقبال. لا يحتوي على بيانات طبية.'
                    : 'Show this code at reception. It contains no clinical data.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
