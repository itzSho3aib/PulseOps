import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_colors.dart';
import 'api_client.dart';
import 'api_endpoints.dart';

/// Shared editor for the backend address used by installed desktop/mobile
/// builds. Web is served by the same backend and intentionally stays on the
/// page origin, so callers should only show this on native platforms.
///
/// Returns true when the address was changed. Callers that already have a
/// session must sign out afterwards because tokens are backend-specific.
Future<bool> showServerAddressDialog(
  BuildContext context, {
  required bool isAr,
}) async {
  final prefs = await SharedPreferences.getInstance();
  if (!context.mounted) return false;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final controller = TextEditingController(text: ApiEndpoints.baseUrl);
  String? error;

  final changed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(
              isAr ? 'عنوان خادم PulseOps' : 'PulseOps server address',
            ),
            content: SizedBox(
              width: 520,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr
                        ? 'أدخل عنوان الخادم الذي يشغّل واجهة PulseOps API. هذا الإعداد للتطبيقات المثبتة على الأجهزة فقط.'
                        : 'Enter the server that runs the PulseOps API. This setting is for installed desktop and mobile apps only.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: isDark ? AppColors.slate400 : AppColors.slate600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    keyboardType: TextInputType.url,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      hintText: 'https://pulseops.example.com/api/v1',
                      errorText: error,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'https://pulseops.example.com  •  http://192.168.1.10:8001',
                    style: TextStyle(fontSize: 11, color: AppColors.slate600),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await prefs.remove(ApiEndpoints.serverUrlPreferenceKey);
                  ApiEndpoints.setServerOverride(null);
                  ApiClient().applyBaseUrl();
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(true);
                  }
                },
                child: Text(isAr ? 'العودة للافتراضي' : 'Use default'),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(isAr ? 'إلغاء' : 'Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final normalized = ApiEndpoints.normalizeServerUrl(
                    controller.text,
                  );
                  if (normalized.isEmpty) {
                    setDialogState(() {
                      error = isAr
                          ? 'أدخل عنواناً صحيحاً يتضمن اسم النطاق أو IP.'
                          : 'Enter a valid host name or IP address.';
                    });
                    return;
                  }
                  await prefs.setString(
                    ApiEndpoints.serverUrlPreferenceKey,
                    normalized,
                  );
                  ApiEndpoints.setServerOverride(normalized);
                  ApiClient().applyBaseUrl();
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(true);
                  }
                },
                child: Text(isAr ? 'حفظ' : 'Save'),
              ),
            ],
          );
        },
      );
    },
  );

  controller.dispose();
  return changed == true;
}
