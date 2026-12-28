import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/spooky_profile.dart';

class ProfileService {
  ProfileService._() {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      final cookie = await _storage.read(key: _cookieKey);
      if (cookie != null && cookie.isNotEmpty) options.headers['Cookie'] = cookie;
      handler.next(options);
    }));
  }

  static final ProfileService instance = ProfileService._();
  static const _cookieKey = 'spooky_auth_session_cookie';
  static const _apiUrl = 'https://br-wild-glitter-bh9mvml5-profileapi.compute.c-10.eu-central-1.aws.neon.tech/';
  final _storage = const FlutterSecureStorage();
  final _dio = Dio(BaseOptions(
    baseUrl: _apiUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    headers: const {'Accept': 'application/json', 'Content-Type': 'application/json'},
  ));

  Future<SpookyProfile> getProfile() async {
    final response = await _dio.get('');
    return _profileFrom(response.data);
  }

  Future<SpookyProfile> updateProfile({
    required String username,
    required String displayName,
    required String bio,
    required String avatarKey,
  }) async {
    final response = await _dio.put('', data: {
      'username': username,
      'displayName': displayName,
      'bio': bio,
      'avatarKey': avatarKey,
    });
    return _profileFrom(response.data);
  }

  SpookyProfile _profileFrom(dynamic body) {
    if (body is Map && body['profile'] is Map) {
      return SpookyProfile.fromJson(Map<String, dynamic>.from(body['profile'] as Map));
    }
    final message = body is Map ? body['error'] : null;
    throw ProfileException(message is String ? message : 'Could not load your profile.');
  }

  static String readableError(Object error) {
    if (error is ProfileException) return error.message;
    if (error is DioException) {
      final body = error.response?.data;
      if (body is Map && body['error'] is String) return body['error'] as String;
      if (error.response?.statusCode == 401) return 'Your session has expired. Sign in again.';
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return 'Could not reach Spooky. Check your connection and try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}

class ProfileException implements Exception {
  const ProfileException(this.message);
  final String message;
}
