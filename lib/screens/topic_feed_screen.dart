import 'package:flutter/material.dart';
import '../models/post.dart';
import '../services/social_service.dart';
import '../theme/app_theme.dart';
import '../widgets/post_card.dart';

class TopicFeedScreen extends StatefulWidget {
  const TopicFeedScreen({super.key,required this.topic});
  final String topic;
  @override State<TopicFeedScreen> createState()=>_TopicFeedScreenState();
}
class _TopicFeedScreenState extends State<TopicFeedScreen>{
  late Future<List<SpookyPost>> _future;
  @override void initState(){super.initState();_future=SocialService.instance.getTopicPosts(widget.topic);}
  Future<void> _refresh()async{final next=SocialService.instance.getTopicPosts(widget.topic);setState(()=>_future=next);await next;}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.topic)),
    body:RefreshIndicator(color:AppTheme.lavender,onRefresh:_refresh,child:FutureBuilder<List<SpookyPost>>(future:_future,builder:(context,snapshot){
      if(snapshot.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator(color:AppTheme.lavender));
      if(snapshot.hasError)return _empty(Icons.cloud_off_outlined,'Could not load this topic',SocialService.readableError(snapshot.error!),true);
      final posts=snapshot.data??[];
      if(posts.isEmpty)return _empty(Icons.forum_outlined,'No conversations yet','Be the first to share something in this topic.',false);
      return ListView(padding:const EdgeInsets.fromLTRB(16,12,16,24),children:[
        Padding(padding:const EdgeInsets.fromLTRB(4,0,4,15),child:Text('Conversations about ${widget.topic}',style:const TextStyle(color:AppTheme.muted,fontSize:12))),
        ...posts.map((post)=>PostCard(post:post,onLike:(active)=>_reaction(post,active))),
      ]);
    })),
  );
  Future<void> _reaction(SpookyPost post,bool active)async{
    try{await SocialService.instance.setReaction(post.id,active);}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(SocialService.readableError(e))));}
  }
  Widget _empty(IconData icon,String title,String message,bool retry)=>Center(child:Padding(padding:const EdgeInsets.all(28),child:Column(mainAxisSize:MainAxisSize.min,children:[
    Icon(icon,color:AppTheme.lavender,size:36),const SizedBox(height:12),Text(title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w800)),const SizedBox(height:6),
    Text(message,textAlign:TextAlign.center,style:const TextStyle(color:AppTheme.muted,fontSize:12,height:1.5)),
    if(retry)TextButton(onPressed:()=>setState(()=>_future=SocialService.instance.getTopicPosts(widget.topic)),child:const Text('Try again')),
  ])));
}
