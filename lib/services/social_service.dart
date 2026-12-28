import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/post.dart';
class SocialService {
 SocialService._(){_dio.interceptors.add(InterceptorsWrapper(onRequest:(o,h)async{final c=await _storage.read(key:_cookieKey);if(c!=null&&c.isNotEmpty)o.headers['Cookie']=c;h.next(o);}));}
 static final instance=SocialService._(); static const _cookieKey='spooky_auth_session_cookie';
 static const _baseUrl='https://br-wild-glitter-bh9mvml5-profileapi.compute.c-10.eu-central-1.aws.neon.tech/';
 final _storage=const FlutterSecureStorage();
 final _dio=Dio(BaseOptions(baseUrl:_baseUrl,connectTimeout:const Duration(seconds:15),receiveTimeout:const Duration(seconds:20),headers:const {'Accept':'application/json','Content-Type':'application/json'}));
 Future<List<SpookyPost>> getPosts({String feed='for-you'})async{final r=await _dio.get('posts',queryParameters:{'feed':feed,'limit':40});return (r.data['posts'] as List? ?? const[]).map((x)=>SpookyPost.fromJson(Map<String,dynamic>.from(x))).toList();}
 Future<SpookyPost> createPost({required String body,required String topic,required bool confession})async{final r=await _dio.post('posts',data:{'body':body,'topic':topic,'isConfession':confession});return SpookyPost.fromJson(Map<String,dynamic>.from(r.data['post']));}
 Future<Map<String,dynamic>> setReaction(String id,bool active)async{final r=await _dio.put('posts/$id/reaction',data:{'active':active});return Map<String,dynamic>.from(r.data);}
 Future<bool> setFollow(String id,bool active)async{final r=await _dio.put('users/$id/follow',data:{'active':active});return r.data['following']==true;}
 Future<bool> setBlock(String id,bool active)async{final r=await _dio.put('users/$id/block',data:{'active':active});return r.data['blocked']==true;}
 Future<List<Map<String,dynamic>>> getBlocks()async{final r=await _dio.get('blocks');return (r.data['blocks'] as List? ?? const[]).map((x)=>Map<String,dynamic>.from(x)).toList();}
 Future<void> report({required String targetType,required String targetId,required String reason,String details=''})async{await _dio.post('reports',data:{'targetType':targetType,'targetId':targetId,'reason':reason,'details':details});}
 Future<List<Map<String,dynamic>>> getComments(String id)async{final r=await _dio.get('posts/$id/comments');return (r.data['comments'] as List? ?? const[]).map((x)=>Map<String,dynamic>.from(x)).toList();}
 Future<void> addComment(String id,String body)async{await _dio.post('posts/$id/comments',data:{'body':body});}
 static String readableError(Object error){if(error is DioException){final d=error.response?.data;if(d is Map&&d['error'] is String)return d['error'] as String;if(error.type==DioExceptionType.connectionError||error.type==DioExceptionType.connectionTimeout||error.type==DioExceptionType.receiveTimeout)return 'Could not connect. Check your internet connection and try again.';}return 'Something went wrong. Please try again.';}
}