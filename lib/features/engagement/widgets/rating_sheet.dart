import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../providers/engagement_providers.dart';

Future<bool> showRatingSheet(
  BuildContext context,
  WidgetRef ref, {
  required String? appointmentId,
  required String? doctorId,
  String? doctorName,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _RatingSheet(
      appointmentId: appointmentId,
      doctorId: doctorId,
      doctorName: doctorName,
    ),
  );
  return result == true;
}

class _RatingSheet extends ConsumerStatefulWidget {
  final String? appointmentId;
  final String? doctorId;
  final String? doctorName;

  const _RatingSheet({
    this.appointmentId,
    this.doctorId,
    this.doctorName,
  });

  @override
  ConsumerState<_RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends ConsumerState<_RatingSheet> {
  final _comment = TextEditingController();
  int _doctorStars = 0;
  int _receptionStars = 0;
  String? _receptionistId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_doctorStars == 0 && _receptionStars == 0) {
      setState(() => _error = 'اختر تقييمًا للطبيب أو الاستقبال أولًا.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(engagementApiProvider).rateVisit(
            appointmentId: widget.appointmentId,
            doctorId: widget.doctorId,
            receptionistUserId: _receptionistId,
            doctorStars: _doctorStars == 0 ? null : _doctorStars,
            receptionistStars: _receptionStars == 0 ? null : _receptionStars,
            comment: _comment.text.trim(),
          );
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
        _error = 'تعذر إرسال التقييم. حاول مرة أخرى.';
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
    final receptionists = ref.watch(receptionistsProvider);

    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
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
                    color: muted.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.navy.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      LucideIcons.star,
                      color: AppColors.amber,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'قيّم زيارتك' : 'Rate your visit',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: text,
                          ),
                        ),
                        Text(
                          isAr
                              ? 'رأيك يساعدنا على تحسين الخدمة'
                              : 'Your feedback helps us improve',
                          style: TextStyle(fontSize: 11.5, color: muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _starsRow(
                isAr ? 'الطبيب' : 'Doctor',
                widget.doctorName ?? '',
                _doctorStars,
                (value) => setState(() => _doctorStars = value),
                text,
                muted,
              ),
              const SizedBox(height: 14),
              receptionists.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
                data: (items) {
                  if (items.isEmpty) return const SizedBox.shrink();
                  // Preselect the first receptionist so a stars-only rating is
                  // still attached to a real staff member on the server.
                  _receptionistId ??= items.first.id;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _starsRow(
                        isAr ? 'موظف الاستقبال' : 'Receptionist',
                        items
                            .firstWhere(
                              (item) => item.id == _receptionistId,
                              orElse: () => items.first,
                            )
                            .fullName,
                        _receptionStars,
                        (value) => setState(() => _receptionStars = value),
                        text,
                        muted,
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _receptionistId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: isAr
                              ? 'اختر موظف الاستقبال'
                              : 'Choose receptionist',
                          isDense: true,
                        ),
                        items: items
                            .map(
                              (item) => DropdownMenuItem(
                                value: item.id,
                                child: Text(
                                  item.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _receptionistId = value),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _comment,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  hintText: isAr
                      ? 'اكتب ملاحظاتك (اختياري)'
                      : 'Add a comment (optional)',
                  alignLabelWithHint: true,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(LucideIcons.send, size: 16),
                  label: Text(isAr ? 'إرسال التقييم' : 'Submit rating'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _starsRow(
    String label,
    String name,
    int value,
    ValueChanged<int> onChanged,
    Color text,
    Color muted,
  ) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: text,
                ),
              ),
              if (name.trim().isNotEmpty)
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: muted),
                ),
            ],
          ),
        ),
        ...List.generate(5, (index) {
          final star = index + 1;
          return IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => onChanged(star),
            icon: Icon(
              star <= value ? LucideIcons.star : LucideIcons.star,
              color: star <= value ? AppColors.amber : muted.withOpacity(0.35),
              size: 24,
            ),
          );
        }),
      ],
    );
  }
}
