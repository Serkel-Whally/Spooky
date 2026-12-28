import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/post.dart';

class SocialService {
  SocialService._() {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      final cookie = await _storage.read(key: _cookieKey);
      if (cookie != null && cookie.isNotEmpty) options.headers['Cookie'] = cookie;
      handler.next(options);
    }));
  }
  static final SocialService instance = SocialService._();
  static const _cookieKey = 'spooky_auth_session_cookie';
  static const _baseUrl = 'https://br-wild-glitter-bh9mvml5-profileapi.compute.c-10.eu-central-1.aws.neon.tech/';
  final _storage = const FlutterSecureStorage();
  final _dio = Dio(BaseOptions(baseUrl: _baseUrl, connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 20), headers: const {'Accept': 'application/json', 'Content-Type': 'application/json'}));
  Future<List<SpookyPost>> getPosts({String feed = 'for-you'}) async {
    final response = await _dio.get('posts', queryParameters: {'feed': feed, 'limit': 40});
    final rows = (response.data['posts'] as List? ?? const []);
    return rows.map((row) => SpookyPost.fromJson(Map<String, dynamic>.from(row))).toList();
  }
  Future<SpookyPost> createPost({required String body, required String topic, required bool confession}) async {
    final response = await _dio.post('posts', data: {'body': body, 'topic': topic, 'isConfession': confession});
    return SpookyPost.fromJson(Map<String, dynamic>.from(response.data['post']));
  }
  Future<Map<String, dynamic>> setReaction(String postId, bool active) async {
    final response = await _dio.put('posts/' + postId + '/reaction', data: {'active': active});
    return Map<String, dynamic>.from(response.data);
  }
  Future<bool> setFollow(String userId, bool active) async {
    final response = await _dio.put('users/' + userId + '/follow', data: {'active': active});
    return response.data['following'] == true;
  }
  Future<List<Map<String, dynamic>>> getComments(String postId) async {
    final response = await _dio.get('posts/' + postId + '/comments');
    return (response.data['comments'] as List? ?? const []).map((row) => Map<String, dynamic>.from(row)).toList();
  }
  Future<void> addComment(String postId, String body) async { await _dio.post('posts/' + postId + '/comments', data: {'body': body}); }
  static String readableError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] is String) return data['error'] as String;
      if (error.type == DioExceptionType.connectionError || error.type == DioExceptionType.connectionTimeout || error.type == DioExceptionType.receiveTimeout) return 'Could not connect. Check your internet connection and try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}
