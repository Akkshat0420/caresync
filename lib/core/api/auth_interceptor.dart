import 'dart:async';
import 'dart:convert';

import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/api/response_normalizer.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:dio/dio.dart';

/// Callback invoked when refresh rotation fails so the auth layer logs out cleanly.
typedef SessionExpiredCallback = Future<void> Function();

/// Attaches Bearer JWTs and executes single-flight token refresh on expiry/401.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required TokenStorage tokenStorage,
    required Dio refreshDio,
    required Dio retryDio,
    SessionExpiredCallback? onSessionExpired,
  })  : _tokenStorage = tokenStorage,
        _refreshDio = refreshDio,
        _retryDio = retryDio,
        _onSessionExpired = onSessionExpired;

  final TokenStorage _tokenStorage;
  final Dio _refreshDio;
  final Dio _retryDio;
  SessionExpiredCallback? _onSessionExpired;

  Completer<AuthTokens?>? _refreshCompleter;

  static const String _retriedKey = '_authRetried';
  static const String _skipAuthKey = 'skipAuth';

  set onSessionExpired(SessionExpiredCallback? callback) {
    _onSessionExpired = callback;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[_skipAuthKey] == true ||
        _isPublicAuthPath(options.path) ||
        !_isSameOrigin(options.uri, _retryDio.options.baseUrl)) {
      handler.next(options);
      return;
    }

    var accessToken = await _tokenStorage.readAccessToken();
    if (accessToken != null && isJwtExpiringSoon(accessToken)) {
      final refreshed = await _refreshTokensSingleFlight();
      if (refreshed != null) {
        accessToken = refreshed.accessToken;
      }
    }

    if (accessToken != null && accessToken.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final options = err.requestOptions;

    final canRefresh = status == 401 &&
        options.extra[_skipAuthKey] != true &&
        options.extra[_retriedKey] != true &&
        !_isPublicAuthPath(options.path);

    if (!canRefresh) {
      handler.next(err);
      return;
    }

    final refreshed = await _refreshTokensSingleFlight();
    if (refreshed == null) {
      handler.next(err);
      return;
    }

    final retryOptions = options.copyWith(
      headers: <String, dynamic>{
        ...options.headers,
        'Authorization': 'Bearer ${refreshed.accessToken}',
      },
      extra: <String, dynamic>{
        ...options.extra,
        _retriedKey: true,
      },
    );

    try {
      final response = await _retryDio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  Future<AuthTokens?> _refreshTokensSingleFlight() async {
    final active = _refreshCompleter;
    if (active != null) {
      return active.future;
    }

    final completer = Completer<AuthTokens?>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await _tokenStorage.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await _handleExpiredSession();
        completer.complete(null);
        return null;
      }

      final response = await _refreshDio.post<dynamic>(
        ApiEndpoints.refresh,
        data: <String, dynamic>{'refreshToken': refreshToken},
        options: Options(extra: const <String, dynamic>{_skipAuthKey: true}),
      );

      final tokens = extractTokens(response.data);
      if (tokens == null) {
        await _handleExpiredSession();
        completer.complete(null);
        return null;
      }

      await _tokenStorage.saveTokens(tokens);
      completer.complete(tokens);
      return tokens;
    } on DioException catch (err) {
      final status = err.response?.statusCode;
      if (status == 401 || status == 403) {
        await _handleExpiredSession();
      }
      completer.complete(null);
      return null;
    } catch (_) {
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> _handleExpiredSession() async {
    await _tokenStorage.clearTokens();
    if (_onSessionExpired != null) {
      await _onSessionExpired!();
    }
  }

  static bool _isPublicAuthPath(String path) {
    return path.endsWith(ApiEndpoints.login) ||
        path.endsWith(ApiEndpoints.refresh);
  }

  static bool _isSameOrigin(Uri requestUri, String baseUrl) {
    if (!requestUri.hasScheme || requestUri.host.isEmpty) {
      return true;
    }
    final baseUri = Uri.tryParse(baseUrl);
    if (baseUri == null || baseUri.host.isEmpty) return true;
    return requestUri.scheme.toLowerCase() == baseUri.scheme.toLowerCase() &&
        requestUri.host.toLowerCase() == baseUri.host.toLowerCase() &&
        requestUri.port == baseUri.port;
  }

  /// Extracts `{ accessToken, refreshToken }` from root, `data`, or `tokens` containers.
  static AuthTokens? extractTokens(Object? payload) {
    final root = ResponseNormalizer.asMap(payload);
    if (root == null) return null;

    final data = ResponseNormalizer.asMap(root['data']);
    final candidates = <Map<String, dynamic>>[
      root,
      if (data != null) data,
      if (ResponseNormalizer.asMap(root['tokens']) != null)
        ResponseNormalizer.asMap(root['tokens'])!,
      if (data != null && ResponseNormalizer.asMap(data['tokens']) != null)
        ResponseNormalizer.asMap(data['tokens'])!,
    ];

    for (final map in candidates) {
      final access = ResponseNormalizer.readString(map, const ['accessToken']);
      final refresh = ResponseNormalizer.readString(map, const ['refreshToken']);
      if (access != null && refresh != null) {
        return AuthTokens(accessToken: access, refreshToken: refresh);
      }
    }
    return null;
  }

  /// Checks whether a JWT expires within [skewSeconds].
  static bool isJwtExpiringSoon(String token, {int skewSeconds = 20}) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final normalized = base64Url.normalize(parts[1]);
      final jsonMap = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (jsonMap is! Map<String, dynamic>) return false;
      final exp = jsonMap['exp'];
      if (exp is! num) return false;
      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return exp.toInt() <= nowSec + skewSeconds;
    } catch (_) {
      return false;
    }
  }
}
