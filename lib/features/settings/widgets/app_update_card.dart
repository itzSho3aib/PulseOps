import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/update_service.dart';

class AppUpdateCard extends ConsumerWidget {
  const AppUpdateCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(updateProvider);

    final statusText = state.isChecking
        ? (isAr
              ? 'جارٍ فحص خادم التحديثات...'
              : 'Checking the update server...')
        : state.errorMessage != null
        ? state.errorMessage!
        : state.info?.hasUpdate == true
        ? (isAr
              ? 'الإصدار ${state.info!.version} متاح الآن (بناء ${state.info!.buildNumber}).'
              : 'Version ${state.info!.version} is available (build ${state.info!.buildNumber}).')
        : state.isUpToDate
        ? (isAr
              ? 'أنت على أحدث إصدار متاح.'
              : 'You are on the latest available version.')
        : (isAr
              ? 'افحص التحديثات للتأكد من حصولك على آخر نسخة.'
              : 'Check for updates to make sure you have the latest build.');

    final statusColor = state.errorMessage != null
        ? AppColors.rose
        : state.info?.hasUpdate == true
        ? AppColors.amber
        : AppColors.success;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withAlpha(8) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.black).withAlpha(14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.electricCyan.withAlpha(22),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  LucideIcons.refreshCw,
                  color: AppColors.electricCyan,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'تحديثات التطبيق' : 'App updates',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAr
                          ? 'الإصدار الحالي ${state.currentVersion} (بناء ${state.currentBuild})'
                          : 'Current version ${state.currentVersion} (build ${state.currentBuild})',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white60 : AppColors.slate600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: state.errorMessage != null
                  ? AppColors.rose
                  : state.isUpToDate
                  ? statusColor
                  : (isDark ? Colors.white70 : AppColors.slate600),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: state.isChecking
                    ? null
                    : () => ref
                          .read(updateProvider.notifier)
                          .checkForUpdates(force: true),
                icon: state.isChecking
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(LucideIcons.search, size: 16),
                label: Text(isAr ? 'فحص التحديثات' : 'Check for updates'),
              ),
              if (state.info?.hasUpdate == true)
                FilledButton.icon(
                  onPressed: () async {
                    final opened = await ref
                        .read(updateProvider.notifier)
                        .launchDownload();
                    if (!context.mounted) return;
                    if (!opened) {
                      final uri = ref
                          .read(updateProvider.notifier)
                          .downloadUriForCurrentPlatform();
                      final messenger = ScaffoldMessenger.of(context);
                      messenger
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              uri == null
                                  ? (isAr
                                        ? 'لا يوجد رابط تحديث مناسب لهذه المنصة حاليًا.'
                                        : 'No update link is available for this platform yet.')
                                  : (isAr
                                        ? 'تعذر فتح رابط التحديث تلقائيًا. يمكنك نسخه وفتحه في المتصفح.'
                                        : 'Could not open the update link automatically. Copy it and open it in your browser.'),
                            ),
                            action: uri == null
                                ? null
                                : SnackBarAction(
                                    label: isAr ? 'نسخ الرابط' : 'Copy link',
                                    onPressed: () async {
                                      await Clipboard.setData(
                                        ClipboardData(text: uri.toString()),
                                      );
                                      messenger
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(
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
                    }
                  },
                  icon: const Icon(LucideIcons.download, size: 16),
                  label: Text(isAr ? 'تحديث الآن' : 'Update now'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
