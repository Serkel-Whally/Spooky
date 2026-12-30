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
 Future<List<Map<String,dynamic>>> getTopics()async{final r=await _dio.get('topics');return (r.data['topics'] as List? ?? const[]).map((x)=>Map<String,dynamic>.from(x)).toList();}
 Future<Map<String,dynamic>> search(String query)async{final r=await _dio.get('explore/search',queryParameters:{'q':query.trim(),'limit':20});final data=Map<String,dynamic>.from(r.data as Map);return {'users':(data['users'] as List? ?? const[]).map((x)=>Map<String,dynamic>.from(x)).toList(),'posts':(data['posts'] as List? ?? const[]).map((x)=>SpookyPost.fromJson(Map<String,dynamic>.from(x))).toList()};}
 Future<List<SpookyPost>> getTopicPosts(String topic)async{final r=await _dio.get('topics/feed',queryParameters:{'topic':topic,'limit':40});return (r.data['posts'] as List? ?? const[]).map((x)=>SpookyPost.fromJson(Map<String,dynamic>.from(x))).toList();}
 Future<SpookyPost> createPost({required String body,required String topic,required bool confession})async{final r=await _dio.post('posts',data:{'body':body,'topic':topic,'isConfession':confession});return SpookyPost.fromJson(Map<String,dynamic>.from(r.data['post']));}
 Future<Map<String,dynamic>> setReaction(String id,bool active)async{final r=await _dio.put('posts/$id/reaction',data:{'active':active});return Map<String,dynamic>.from(r.data);}
 Future<bool> setFollow(String id,bool active)async{final r=await _dio.put('users/$id/follow',data:{'active':active});return r.data['following']==true;}
 Future<bool> setBlock(String id,bool active)async{final r=await _dio.put('users/$id/block',data:{'active':active});return r.data['blocked']==true;}
 Future<List<Map<String,dynamic>>> getBlocks()async{final r=await _dio.get('blocks');return (r.data['blocks'] as List? ?? const[]).map((x)=>Map<String,dynamic>.from(x)).toList();}
 Future<void> report({required String targetType,required String targetId,required String reason,String details=''})async{await _dio.post('reports',data:{'targetType':targetType,'targetId':targetId,'reason':reason,'details':details});}
 Future<List<Map<String,dynamic>>> getComments(String id)async{final r=await _dio.get('posts/$id/comments');return (r.data['comments'] as List? ?? const[]).map((x)=>Map<String,dynamic>.from(x)).toList();}
 Future<void> addComment(String id,String body)async{await _dio.post('posts/$id/comments',data:{'body':body});}

 Future<List<Map<String,dynamic>>> getCommunities({String query=''})async{final r=await _dio.get('communities',queryParameters:{if(query.trim().isNotEmpty)'q':query.trim(),'limit':40});return (r.data['communities'] as List? ?? const[]).map((x)=>Map<String,dynamic>.from(x)).toList();}
 Future<Map<String,dynamic>> createCommunity({required String name,required String slug,required String description,required String category})async{final r=await _dio.post('communities',data:{'name':name,'slug':slug,'description':description,'category':category});return Map<String,dynamic>.from(r.data['community']);}
 Future<bool> setCommunityMembership(String id,bool active)async{final r=await _dio.put('communities/$id/membership',data:{'active':active});return active?r.data['joined']==true:r.data['left']==true;}
 Future<List<SpookyPost>> getCommunityPosts(String id)async{final r=await _dio.get('communities/$id/posts',queryParameters:{'limit':40});return (r.data['posts'] as List? ?? const[]).map((x)=>SpookyPost.fromJson(Map<String,dynamic>.from(x))).toList();}
 Future<SpookyPost> createCommunityPost(String id,{required String body,required String topic,required bool confession})async{final r=await _dio.post('communities/$id/posts',data:{'body':body,'topic':topic,'isConfession':confession});return SpookyPost.fromJson(Map<String,dynamic>.from(r.data['post']));}
 Future<List<Map<String,dynamic>>> getCommunityMembers(String id)async{final r=await _dio.get('communities/$id/members');return (r.data['members'] as List? ?? const[]).map((x)=>Map<String,dynamic>.from(x)).toList();}
 Future<void> setCommunityMemberRole(String communityId,String userId,String role)async{await _dio.put('communities/$communityId/members/$userId',data:{'role':role});}
 Future<void> removeCommunityMember(String communityId,String userId)async{await _dio.delete('communities/$communityId/members/$userId');}
 Future<List<Map<String,dynamic>>> getNotifications()async{final r=await _dio.get('notifications',queryParameters:{'limit':60});return (r.data['notifications'] as List? ?? const[]).map((x)=>Map<String,dynamic>.from(x)).toList();}
 Future<void> markNotificationRead([String? id])async{await _dio.put('notifications/read',data:{'id':id});}
 static String readableError(Object error){if(error is DioException){final d=error.response?.data;if(d is Map&&d['error'] is String)return d['error'] as String;if(error.type==DioExceptionType.connectionError||error.type==DioExceptionType.connectionTimeout||error.type==DioExceptionType.receiveTimeout)return 'Could not connect. Check your internet connection and try again.';}return 'Something went wrong. Please try again.';}
}