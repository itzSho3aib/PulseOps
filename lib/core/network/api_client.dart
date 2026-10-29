import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_endpoints.dart';
import 'firestore_interceptor.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late final Dio dio;
  static const String tokenKey = 'pulseops_access_token';
  static const String refreshTokenKey = 'pulseops_refresh_token';

  String? _cachedToken;
  String? _cachedRefreshToken;
  Future<bool>? _refreshInFlight;

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(FirestoreInterceptor());

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (e, handler) async {
          if (kDebugMode) {
            print(
              '[PulseOps API Error] ${e.type}: ${e.message} (${e.response?.statusCode})',
            );
            if (e.response?.data != null) {
              print('[PulseOps API Response] ${e.response?.data}');
            }
          }

          final request = e.requestOptions;
          final status = e.response?.statusCode;
          final alreadyRetried = request.extra['pulseops_retried'] == true;
          final isAuthCall = _isAuthEndpoint(request.path);

          // Access tokens are short lived. Refresh them silently and replay the
          // original request so a saved login never turns into a logout just
          // because the app sat idle or the backend restarted.
          if (status == 401 && !alreadyRetried && !isAuthCall) {
            final refreshed = await _refreshAccessToken();
            if (refreshed) {
              try {
                final token = await getToken();
                final retryRequest = request.copyWith(
                  headers: {
                    ...request.headers,
                    if (token != null && token.isNotEmpty)
                      'Authorization': 'Bearer $token',
                  },
                  extra: {...request.extra, 'pulseops_retried': true},
                );
                final response = await dio.fetch<dynamic>(retryRequest);
                return handler.resolve(response);
              } catch (retryError) {
                if (retryError is DioException) {
                  return handler.next(retryError);
                }
              }
            }
          }

          return handler.next(e);
        },
      ),
    );
  }

  bool _isAuthEndpoint(String path) {
    return path.contains('/auth/login') ||
        path.contains('/auth/refresh') ||
        path.contains('/auth/register') ||
        path.contains('/auth/password') ||
        path.contains('/auth/email/verify') ||
        path.contains('/auth/phone/verify');
  }

  Future<bool> _refreshAccessToken() {
    return _refreshInFlight ??= _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
  }

  Future<bool> _performRefresh() async {
    final refreshToken = await getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return false;

    try {
      // Use a dedicated client so a failed refresh can never recurse through
      // this interceptor or overwrite the request that triggered it.
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: dio.options.baseUrl,
          connectTimeout: dio.options.connectTimeout,
          receiveTimeout: dio.options.receiveTimeout,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );
      final response = await refreshDio.post(
        ApiEndpoints.refresh,
        data: {'refresh_token': refreshToken},
      );
      final body = response.data;
      final data = body is Map && body['data'] is Map ? body['data'] : body;
      final tokens = data is Map ? data['tokens'] : null;
      if (tokens is! Map) return false;

      final accessToken = tokens['access_token']?.toString();
      final newRefreshToken = tokens['refresh_token']?.toString();
      if (accessToken == null || accessToken.isEmpty) return false;

      await saveToken(accessToken);
      if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
        await saveRefreshToken(newRefreshToken);
      }
      return true;
    } catch (error) {
      if (kDebugMode) {
        print('[PulseOps Auth] Silent token refresh failed: $error');
      }
      // Never clear the saved session here. A temporary network failure must
      // not sign the user out; only the explicit logout button can do that.
      return false;
    }
  }

  /// Applies a server address change without recreating the singleton. The
  /// caller is responsible for clearing the old session and reopening realtime
  /// channels, because tokens are issued per backend.
  void applyBaseUrl() {
    dio.options.baseUrl = ApiEndpoints.baseUrl;
  }

  Future<void> saveToken(String token) async {
    _cachedToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(tokenKey, token);
  }

  Future<void> saveRefreshToken(String token) async {
    _cachedRefreshToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(refreshTokenKey, token);
  }

  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    await saveToken(accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await saveRefreshToken(refreshToken);
    }
  }

  Future<void> clearToken() async {
    _cachedToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(tokenKey);
  }

  Future<void> clearTokens() async {
    _cachedToken = null;
    _cachedRefreshToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(tokenKey);
    await prefs.remove(refreshTokenKey);
  }

  Future<String?> getToken() async {
    if (_cachedToken != null) return _cachedToken;
    final prefs = await SharedPreferences.getInstance();
    _cachedToken = prefs.getString(tokenKey);
    return _cachedToken;
  }

  Future<String?> getRefreshToken() async {
    if (_cachedRefreshToken != null) return _cachedRefreshToken;
    final prefs = await SharedPreferences.getInstance();
    _cachedRefreshToken = prefs.getString(refreshTokenKey);
    return _cachedRefreshToken;
  }
}
