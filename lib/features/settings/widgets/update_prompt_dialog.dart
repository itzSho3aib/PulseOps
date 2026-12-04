import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/update_service.dart';

int? _promptedBuild;
bool _promptIsOpen = false;

/// Called after the launch-time version check (and from the landing/login
/// screens). It only shows one dialog per build per app session.
Future<void> maybeShowUpdatePrompt(BuildContext context, WidgetRef ref) async {
  if (_promptIsOpen) return;
  final state = ref.read(updateProvider);
  final info = state.info;
  if (info == null || !info.hasUpdate) return;
  if (_promptedBuild == info.buildNumber) return;
  if (!context.mounted) return;

  final isAr = Directionality.of(context) == TextDirection.rtl;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  _promptedBuild = info.buildNumber;
  _promptIsOpen = true;

  try {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkCard : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.teal.withAlpha(28),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  LucideIcons.downloadCloud,
                  color: AppColors.teal,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                                child: Text(
                  isAr ? 'تحديث جديد متاح' : 'A new update is available',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                            Text(
                isAr
                ? 'الإصدار ${info.version} (بناء ${info.buildNumber}) متاح الآن. حدّث التطبيق لتحصل على آخر الإصلاحات والتحسينات.'
                : 'Version ${info.version} (build ${info.buildNumber}) is available. Update to get the latest fixes and improvements.',
                style: const TextStyle(fontSize: 13.5, height: 1.6),
              ),
              if ((isAr ? info.notesAr : info.notesEn).isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  isAr ? 'ماذا يحل هذا التحديث:' : 'What this update fixes:',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                for (final note in (isAr ? info.notesAr : info.notesEn))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 3),
                          child: Icon(LucideIcons.check, size: 14, color: AppColors.teal),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(note, style: const TextStyle(fontSize: 12.5, height: 1.5)),
                        ),
                      ],
                    ),
                  ),
              ],
              if (info.releaseName.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                                Text(
                  info.releaseName,
                  style: TextStyle(fontSize: 12, height: 1.45, color: isDark ? Colors.white60 : const Color(0xFF64748B)),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.teal.withAlpha(isDark ? 20 : 12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.shieldCheck,
                      size: 16,
                      color: AppColors.teal,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                                            child: Text(
                        isAr
                        ? 'لن تتأثر بياناتك أو مواعيدك بهذا التحديث.'
                        : 'Your data and appointments are not affected by this update.',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          )),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(isAr ? 'لاحقًا' : 'Later'),
            ),
            FilledButton.icon(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                final launched = await ref
                    .read(updateProvider.notifier)
                    .launchDownload();
                if (launched || !context.mounted) return;

                final uri = ref
                    .read(updateProvider.notifier)
                    .downloadUriForCurrentPlatform();
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr
                            ? 'تعذر فتح رابط التحديث تلقائيًا. يمكنك نسخ الرابط وفتحه في المتصفح.'
                            : 'Could not open the update link automatically. Copy the link and open it in your browser.',
                      ),
                      action: uri == null
                          ? null
                          : SnackBarAction(
                              label: isAr ? 'نسخ الرابط' : 'Copy link',
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: uri.toString()),
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isAr
                                          ? 'تم نسخ رابط التحديث.'
                                          : 'Update link copied.',
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  );
              },
              icon: const Icon(LucideIcons.download, size: 17),
              label: Text(isAr ? 'تحديث الآن' : 'Update now'),
            ),
          ],
        );
      },
    );
  } finally {
    _promptIsOpen = false;
  }
}
