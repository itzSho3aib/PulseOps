import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../network/api_endpoints.dart';

class AppUpdateInfo {
  final String version;
  final int buildNumber;
  final String releaseName;
  final String releaseDate;
  final String? apkUrl;
  final String? exeUrl;
  final String? webUrl;
  final bool hasUpdate;
  final List<String> notesAr;
  final List<String> notesEn;

  const AppUpdateInfo({
    required this.version,
    required this.buildNumber,
    required this.releaseName,
    required this.releaseDate,
    this.apkUrl,
    this.exeUrl,
    this.webUrl,
    this.hasUpdate = false,
    this.notesAr = const [],
    this.notesEn = const [],
  });

  static List<String> _notes(dynamic v) => v is List
      ? v.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
      : const <String>[];

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json, int currentBuild) {
    final downloads = json['downloads'] is Map
        ? Map<String, dynamic>.from(json['downloads'])
        : <String, dynamic>{};
    final platforms = json['platforms'] is Map
        ? Map<String, dynamic>.from(json['platforms'])
        : <String, dynamic>{};
    final android = platforms['android'] is Map
        ? Map<String, dynamic>.from(platforms['android'])
        : <String, dynamic>{};
    final windows = platforms['windows'] is Map
        ? Map<String, dynamic>.from(platforms['windows'])
        : <String, dynamic>{};
    final web = platforms['web'] is Map
        ? Map<String, dynamic>.from(platforms['web'])
        : <String, dynamic>{};

    final rawBuild = json['build_number'];
    final buildNum = rawBuild is int
        ? rawBuild
        : int.tryParse(rawBuild?.toString() ?? '') ?? 0;

    return AppUpdateInfo(
      version: json['version']?.toString() ?? '2.2.1',
      buildNumber: buildNum,
      releaseName: json['release_name']?.toString() ?? 'PulseOps Live Release',
      releaseDate: json['release_date']?.toString() ?? '',
      apkUrl: downloads['apk']?.toString() ?? android['url']?.toString(),
      exeUrl: downloads['exe']?.toString() ?? windows['url']?.toString(),
      webUrl: downloads['web']?.toString() ?? web['url']?.toString(),
      hasUpdate: buildNum > currentBuild,
      notesAr: _notes(json['notes_ar']),
      notesEn: _notes(json['notes_en']),
    );
  }
}

class UpdateState {
  final bool isChecking;
  final AppUpdateInfo? info;
  final String? errorMessage;
  final bool isUpToDate;
  final String currentVersion;
  final int currentBuild;

  const UpdateState({
    this.isChecking = false,
    this.info,
    this.errorMessage,
    this.isUpToDate = false,
    this.currentVersion = '2.2.1',
    this.currentBuild = 9,
  });

  UpdateState copyWith({
    bool? isChecking,
    AppUpdateInfo? info,
    String? errorMessage,
    bool? isUpToDate,
    String? currentVersion,
    int? currentBuild,
    bool clearError = false,
  }) {
    return UpdateState(
      isChecking: isChecking ?? this.isChecking,
      info: info ?? this.info,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isUpToDate: isUpToDate ?? this.isUpToDate,
      currentVersion: currentVersion ?? this.currentVersion,
      currentBuild: currentBuild ?? this.currentBuild,
    );
  }
}

class UpdateNotifier extends StateNotifier<UpdateState> {
  UpdateNotifier() : super(const UpdateState()) {
    _versionLoaded = _loadInstalledVersion();
  }

  Future<void>? _versionLoaded;
  Future<void>? _checkInFlight;
  bool _checkedThisSession = false;
  final CancelToken _cancelToken = CancelToken();
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _cancelToken.cancel('Update notifier disposed');
    super.dispose();
  }

  Future<void> _loadInstalledVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final build = int.tryParse(packageInfo.buildNumber) ?? 0;
      if (mounted) {
        state = state.copyWith(
          currentVersion: packageInfo.version,
          currentBuild: build,
        );
      }
    } catch (_) {
      // Keep the compile-time fallback if platform metadata is unavailable.
    }
  }

  /// Checks the live version manifest once per app session unless [force] is
  /// true (the manual refresh button in Settings passes true).
  Future<void> checkForUpdates({bool force = false}) {
    if (!force && _checkedThisSession) {
      return _checkInFlight ?? Future<void>.value();
    }
    _checkedThisSession = true;
    return _checkInFlight ??= _performCheck().whenComplete(() {
      _checkInFlight = null;
    });
  }

  Future<void> _performCheck() async {
    if (_disposed) return;
    // Never compare the server build against the placeholder build before
    // package_info has read the real installed version.
    await (_versionLoaded ?? Future<void>.value());
    if (_disposed) return;
    state = state.copyWith(isChecking: true, clearError: true);
    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );

      // Primary feed: the manifest published with every build (GitHub, so a
      // new build shows the update popup right away). Falls back to the
      // hosted manifest if GitHub is unreachable.
      Response<dynamic> response;
      try {
        response = await dio.get(
          'https://raw.githubusercontent.com/itzSho3aib/PulseOps/updates/version.json?t=${DateTime.now().millisecondsSinceEpoch}',
          cancelToken: _cancelToken,
        );
        if (response.statusCode != 200 || response.data == null) {
          throw Exception('feed unavailable');
        }
      } catch (_) {
        response = await dio.get(
          'https://pulseops-4ed60.web.app/version.json',
          cancelToken: _cancelToken,
        );
      }
      if (_disposed) return;
      if (response.statusCode != 200 || response.data == null) {
        state = state.copyWith(
          isChecking: false,
          isUpToDate: true,
          clearError: true,
        );
        return;
      }

      dynamic raw = response.data;
      if (raw is String) raw = jsonDecode(raw);
      final data = raw is Map && raw['data'] is Map ? raw['data'] : raw;
      if (data is! Map) {
        state = state.copyWith(
          isChecking: false,
          errorMessage: 'Invalid version response',
        );
        return;
      }

      final updateInfo = AppUpdateInfo.fromJson(
        Map<String, dynamic>.from(data),
        state.currentBuild,
      );
      state = state.copyWith(
        isChecking: false,
        info: updateInfo,
        isUpToDate: !updateInfo.hasUpdate,
        clearError: true,
      );
    } catch (_) {
      if (_disposed) return;
      state = state.copyWith(
        isChecking: false,
        errorMessage:
            'تعذر الاتصال بخادم التحديثات. تحقق من الشبكة وحاول مرة أخرى.',
      );
    }
  }

  String? downloadUrlForCurrentPlatform() {
    final info = state.info;
    if (kIsWeb) return info?.webUrl ?? '/app/';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return info?.apkUrl ?? '/PulseOps.apk';
      case TargetPlatform.windows:
        return info?.exeUrl ?? '/PulseOps.exe';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return info?.webUrl ?? '/app/';
    }
  }

  /// Resolves the manifest's relative download path against the API origin.
  /// This is the exact bug that made the Settings button show
  /// "تعذر فتح رابط التحديث": a relative `/PulseOps.apk` cannot be launched
  /// directly by url_launcher on Android, Windows or the web.
  Uri? downloadUriForCurrentPlatform() {
    final target = downloadUrlForCurrentPlatform();
    if (target == null || target.trim().isEmpty) return null;

    final parsed = Uri.tryParse(target.trim());
    if (parsed == null) return null;
    if (parsed.hasScheme) return parsed;

    final apiBase = Uri.tryParse(ApiEndpoints.baseUrl);
    if (apiBase != null && apiBase.hasScheme) {
      final rootPath = apiBase.path.replaceFirst(RegExp(r'/api/v1/?$'), '');
      final root = apiBase.replace(
        path: rootPath.isEmpty ? '/' : rootPath,
        query: null,
        fragment: null,
      );
      return root.resolveUri(parsed);
    }

    // Web builds normally have an absolute API URL. This is a last-resort
    // relative resolution for local development and same-origin deployments.
    return Uri.base.resolveUri(parsed);
  }

  Future<bool> launchDownload() async {
    final uri = downloadUriForCurrentPlatform();
    if (uri == null) return false;

    try {
      if (kIsWeb) {
        // A relative URL and LaunchMode.externalApplication are both rejected
        // by url_launcher's web implementation. Open the absolute URL in a
        // new tab and add a cache-busting version so a cached PWA shell does
        // not simply reload the old build.
        var target = uri;
        final info = state.info;
        if (info != null && info.buildNumber > 0) {
          target = uri.replace(
            queryParameters: {
              ...uri.queryParameters,
              'v': '${info.buildNumber}',
            },
          );
        }
        return launchUrl(target, webOnlyWindowName: '_self');
      }

      // Android (APK), Windows (EXE) and desktop browsers: let the platform
      // browser download the artifact. Do not gate this on canLaunchUrl —
      // several platforms report false for direct binary downloads even though
      // launchUrl succeeds.
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return true;
      }
      return await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {
      return false;
    }
  }
}

final updateProvider = StateNotifierProvider<UpdateNotifier, UpdateState>((
  ref,
) {
  return UpdateNotifier();
});
