import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/auth_user.dart';

class AuthService {
  AuthService._() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final cookie = await _secureStorage.read(key: _cookieKey);
        if (cookie != null && cookie.isNotEmpty) {
          options.headers['Cookie'] = cookie;
        }
        handler.next(options);
      },
      onResponse: (response, handler) async {
        await _saveCookies(response.headers.map['set-cookie'] ?? const []);
        handler.next(response);
      },
    ));
  }

  static final AuthService instance = AuthService._();

  static const String _baseUrl =
      'https://ep-dark-resonance-bh5jax3c.neonauth.c-10.eu-central-1.aws.neon.tech/spooky/auth';
  static const String _cookieKey = 'spooky_auth_session_cookie';

  final Dio _dio = Dio(BaseOptions(
    baseUrl: '$_baseUrl/',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 15),
    headers: const {'Accept': 'application/json', 'Content-Type': 'application/json'},
  ));
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Future<AuthUser> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    final response = await _dio.post('sign-up/email', data: {
      'name': username,
      'email': email.trim(),
      'password': password,
    });
    return _userFromResponse(response.data);
  }

  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post('sign-in/email', data: {
      'email': email.trim(),
      'password': password,
    });
    return _userFromResponse(response.data);
  }

  Future<AuthUser?> getSession() async {
    try {
      final response = await _dio.get('get-session');
      final data = _asMap(response.data);
      final user = data?['user'];
      if (user is! Map) return null;
      return AuthUser.fromJson(Map<String, dynamic>.from(user));
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await _secureStorage.delete(key: _cookieKey);
        return null;
      }
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _dio.post('sign-out');
    } catch (_) {
      // Clear the local session even when the device is offline.
    } finally {
      await _secureStorage.delete(key: _cookieKey);
    }
  }

  AuthUser _userFromResponse(dynamic body) {
    final data = _asMap(body);
    final user = data?['user'];
    if (user is! Map) {
      throw const AuthException('The authentication service returned an unexpected response.');
    }
    return AuthUser.fromJson(Map<String, dynamic>.from(user));
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  Future<void> _saveCookies(List<String> setCookieHeaders) async {
    if (setCookieHeaders.isEmpty) return;
    final current = await _secureStorage.read(key: _cookieKey) ?? '';
    final cookies = <String, String>{};

    for (final part in current.split(';')) {
      final separator = part.indexOf('=');
      if (separator > 0) {
        cookies[part.substring(0, separator).trim()] = part.substring(separator + 1).trim();
      }
    }

    for (final header in setCookieHeaders) {
      final pair = header.split(';').first.trim();
      final separator = pair.indexOf('=');
      if (separator <= 0) continue;
      final name = pair.substring(0, separator).trim();
      final value = pair.substring(separator + 1).trim();
      if (value.isEmpty) {
        cookies.remove(name);
      } else {
        cookies[name] = value;
      }
    }

    if (cookies.isEmpty) {
      await _secureStorage.delete(key: _cookieKey);
    } else {
      await _secureStorage.write(
        key: _cookieKey,
        value: cookies.entries.map((entry) => '${entry.key}=${entry.value}').join('; '),
      );
    }
  }

  static String readableError(Object error) {
    if (error is AuthException) return error.message;
    if (error is DioException) {
      final body = error.response?.data;
      if (body is Map) {
        final message = body['message'] ?? body['error'];
        if (message is String && message.isNotEmpty) return message;
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError) {
        return 'Could not reach Spooky. Check your connection and try again.';
      }
      if (error.response?.statusCode == 401) return 'Your session has expired. Please sign in again.';
      return 'We could not complete that request. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}
