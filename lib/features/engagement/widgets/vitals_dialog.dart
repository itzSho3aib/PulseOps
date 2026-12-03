import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../providers/engagement_providers.dart';

Future<bool> showVitalsDialog(
  BuildContext context,
  WidgetRef ref, {
  required String appointmentId,
  required String patientName,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _VitalsDialog(
      appointmentId: appointmentId,
      patientName: patientName,
    ),
  );
  return result == true;
}

class _VitalsDialog extends ConsumerStatefulWidget {
  final String appointmentId;
  final String patientName;

  const _VitalsDialog({
    required this.appointmentId,
    required this.patientName,
  });

  @override
  ConsumerState<_VitalsDialog> createState() => _VitalsDialogState();
}

class _VitalsDialogState extends ConsumerState<_VitalsDialog> {
  final _systolic = TextEditingController();
  final _diastolic = TextEditingController();
  final _pulse = TextEditingController();
  final _temperature = TextEditingController();
  final _spo2 = TextEditingController();
  final _weight = TextEditingController();
  final _height = TextEditingController();
  final _notes = TextEditingController();
  final _location = TextEditingController(text: 'Vitals room');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _systolic.dispose();
    _diastolic.dispose();
    _pulse.dispose();
    _temperature.dispose();
    _spo2.dispose();
    _weight.dispose();
    _height.dispose();
    _notes.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final systolic = int.tryParse(_systolic.text.trim());
    final diastolic = int.tryParse(_diastolic.text.trim());
    final pulse = int.tryParse(_pulse.text.trim());
    final temperature = double.tryParse(_temperature.text.trim());
    final spo2 = int.tryParse(_spo2.text.trim());
    final weight = double.tryParse(_weight.text.trim());
    final height = int.tryParse(_height.text.trim());

    if (systolic == null && diastolic == null && pulse == null) {
      setState(() => _error = 'سجّل ضغط الدم أو النبض على الأقل.');
      return;
    }
    if ((systolic != null && (systolic < 50 || systolic > 300)) ||
        (diastolic != null && (diastolic < 30 || diastolic > 200))) {
      setState(() => _error = 'قيم ضغط الدم غير صحيحة.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(engagementApiProvider).recordVitals(
            appointmentId: widget.appointmentId,
            systolic: systolic,
            diastolic: diastolic,
            pulse: pulse,
            temperatureC: temperature == null ? null : (temperature * 10).round(),
            spo2: spo2,
            weightG: weight == null ? null : (weight * 1000).round(),
            heightCm: height,
            notes: _notes.text.trim(),
            location: _location.text.trim(),
          );
      ref.invalidate(vitalsProvider(widget.appointmentId));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on EngagementException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'تعذر تسجيل العلامات الحيوية. حاول مرة أخرى.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;

    return AlertDialog(
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      contentPadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.pulseTeal.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              LucideIcons.heartPulse,
              color: AppColors.pulseTeal,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'العلامات الحيوية' : 'Vitals',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: text,
                  ),
                ),
                Text(
                  widget.patientName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _field(
                      isAr ? 'الانقباضي' : 'Systolic',
                      _systolic,
                      '120',
                      TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _field(
                      isAr ? 'الانبساطي' : 'Diastolic',
                      _diastolic,
                      '80',
                      TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _field(
                      isAr ? 'النبض' : 'Pulse',
                      _pulse,
                      '72',
                      TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _field(
                      isAr ? 'الحرارة °C' : 'Temp °C',
                      _temperature,
                      '36.8',
                      const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _field(
                      isAr ? 'الأكسجين %' : 'SpO₂ %',
                      _spo2,
                      '98',
                      TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _field(
                      isAr ? 'الوزن كجم' : 'Weight kg',
                      _weight,
                      '70',
                      const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _field(
                      isAr ? 'الطول سم' : 'Height cm',
                      _height,
                      '170',
                      TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _field(
                isAr ? 'الموقع' : 'Location',
                _location,
                'Vitals room',
                TextInputType.text,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notes,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: isAr ? 'ملاحظات' : 'Notes',
                  isDense: true,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(isAr ? 'إلغاء' : 'Cancel'),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.teal,
            foregroundColor: Colors.white,
          ),
          icon: _saving
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(LucideIcons.check, size: 15),
          label: Text(isAr ? 'حفظ' : 'Save'),
        ),
      ],
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String hint,
    TextInputType keyboardType,
  ) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
      ),
    );
  }
}
