import 'package:flutter/material.dart';
import '../models/post.dart';
import '../services/social_service.dart';
import '../theme/app_theme.dart';
class PostCard extends StatefulWidget {
 const PostCard({super.key,required this.post,this.onLike});
 final SpookyPost post; final ValueChanged<bool>? onLike;
 @override State<PostCard> createState()=>_PostCardState();
}
class _PostCardState extends State<PostCard>{
 late bool liked=widget.post.isLiked,following=widget.post.isFollowing;
 late int likes=widget.post.reactions,commentsCount=widget.post.replies;
 bool followBusy=false;
 @override void didUpdateWidget(covariant PostCard old){super.didUpdateWidget(old);if(old.post!=widget.post){liked=widget.post.isLiked;following=widget.post.isFollowing;likes=widget.post.reactions;commentsCount=widget.post.replies;}}
 void _message(String value)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));
 Future<void> _toggleFollow()async{if(followBusy)return;final old=following;setState((){following=!following;followBusy=true;});try{final v=await SocialService.instance.setFollow(widget.post.authorId,following);if(mounted)setState(()=>following=v);}catch(e){if(mounted){setState(()=>following=old);_message(SocialService.readableError(e));}}finally{if(mounted)setState(()=>followBusy=false);}}
 Future<void> _report()async{
  const reasons={'harassment':'Harassment or bullying','hate':'Hate or discrimination','violence':'Violence or threats','sexual_content':'Sexual content','spam':'Spam or scam','self_harm':'Self-harm concern','other':'Something else'};
  String reason='spam';final details=TextEditingController();
  final choice=await showModalBottomSheet<String>(context:context,isScrollControlled:true,backgroundColor:AppTheme.surfaceRaised,builder:(ctx)=>StatefulBuilder(builder:(ctx,setSheet)=>Padding(padding:EdgeInsets.fromLTRB(18,18,18,MediaQuery.of(ctx).viewInsets.bottom+18),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
   const Text('Report this post',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),const SizedBox(height:8),const Text('Reports help keep Spooky safe. Our moderation team can review the details.',style:TextStyle(color:AppTheme.muted)),
   const SizedBox(height:8),...reasons.entries.map((e)=>RadioListTile<String>(dense:true,contentPadding:EdgeInsets.zero,value:e.key,groupValue:reason,title:Text(e.value,style:const TextStyle(fontSize:13)),onChanged:(v)=>setSheet(()=>reason=v??reason))),
   TextField(controller:details,maxLength:500,maxLines:2,decoration:const InputDecoration(hintText:'Additional details (optional)')),
   SizedBox(width:double.infinity,child:FilledButton(onPressed:()=>Navigator.pop(ctx,reason),child:const Text('Submit report')))
  ]))));
  if(choice==null){details.dispose();return;}
  try{await SocialService.instance.report(targetType:'post',targetId:widget.post.id,reason:choice,details:details.text.trim());if(mounted)_message('Report submitted. Thank you for helping keep Spooky safe.');}catch(e){if(mounted)_message(SocialService.readableError(e));}finally{details.dispose();}
 }
 Future<void> _block()async{
  final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Block this account?'),content:const Text('Their posts will disappear from your feed. You will also stop following each other.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Block account'))]));
  if(yes!=true)return;
  try{await SocialService.instance.setBlock(widget.post.authorId,true);if(mounted){_message('Account blocked. Refresh your feed to remove their posts.');widget.onLike?.call(false);}}catch(e){if(mounted)_message(SocialService.readableError(e));}
 }
 Future<void> _comments()async{
  final controller=TextEditingController();
  await showModalBottomSheet<void>(context:context,isScrollControlled:true,backgroundColor:AppTheme.surfaceRaised,builder:(ctx)=>Padding(padding:EdgeInsets.fromLTRB(18,18,18,MediaQuery.of(ctx).viewInsets.bottom+18),child:SizedBox(height:MediaQuery.of(ctx).size.height*.62,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   const Text('Conversation',style:TextStyle(fontSize:19,fontWeight:FontWeight.w900)),const SizedBox(height:12),
   Expanded(child:FutureBuilder<List<Map<String,dynamic>>>(future:SocialService.instance.getComments(widget.post.id),builder:(ctx,s){if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator(color:AppTheme.lavender));if(s.hasError)return Center(child:Text(SocialService.readableError(s.error!)));final rows=s.data??[];if(rows.isEmpty)return const Center(child:Text('No replies yet. Start the conversation.',style:TextStyle(color:AppTheme.muted)));return ListView.separated(itemCount:rows.length,separatorBuilder:(_,__)=>const Divider(color:AppTheme.line),itemBuilder:(ctx,i){final x=rows[i];final n=x['display_name']?.toString()??'';return ListTile(contentPadding:EdgeInsets.zero,leading:const CircleAvatar(backgroundColor:AppTheme.violet,child:Icon(Icons.person_outline)),title:Text(n.isNotEmpty?n:'@'+(x['username']?.toString()??'unknown'),style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),subtitle:Text(x['body']?.toString()??'',style:const TextStyle(color:Colors.white,height:1.4)));});})),
   Row(children:[Expanded(child:TextField(controller:controller,maxLength:500,decoration:const InputDecoration(hintText:'Write a reply…',counterText:''))),const SizedBox(width:8),IconButton.filled(onPressed:()async{final t=controller.text.trim();if(t.isEmpty)return;try{await SocialService.instance.addComment(widget.post.id,t);controller.clear();if(mounted)setState(()=>commentsCount++);if(ctx.mounted)Navigator.pop(ctx);}catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(SocialService.readableError(e))));}},icon:const Icon(Icons.send_rounded))])
  ]))));
  controller.dispose();
 }
 @override Widget build(BuildContext context){
  final p=widget.post;const colors=[Color(0xFF7452A8),Color(0xFF3D6D70),Color(0xFF8B5476),Color(0xFF58649A)];
  return Container(margin:const EdgeInsets.only(bottom:13),padding:const EdgeInsets.fromLTRB(16,15,16,13),decoration:BoxDecoration(color:AppTheme.surface,borderRadius:BorderRadius.circular(22),border:Border.all(color:AppTheme.line.withValues(alpha:.75))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Row(children:[CircleAvatar(radius:19,backgroundColor:colors[p.avatar%colors.length],child:Text(p.username.isEmpty?'?':p.username.substring(0,1).toUpperCase(),style:const TextStyle(fontWeight:FontWeight.w800))),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(p.username,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:13)),Text(p.handle+' · '+p.time,style:const TextStyle(color:AppTheme.muted,fontSize:11))])),
   if(!p.isMine&&p.authorId.isNotEmpty)TextButton(onPressed:followBusy?null:_toggleFollow,child:Text(following?'Following':'Follow',style:const TextStyle(fontSize:11))),
   if(p.isConfession)_tag('CONFESSION',AppTheme.lavender),
   if(!p.isMine)PopupMenuButton<String>(icon:const Icon(Icons.more_horiz,color:AppTheme.muted),color:AppTheme.surfaceRaised,onSelected:(v){if(v=='report')_report();if(v=='block')_block();},itemBuilder:(_)=>const [PopupMenuItem(value:'report',child:Text('Report post')),PopupMenuItem(value:'block',child:Text('Block account'))])
   ]),const SizedBox(height:14),Text(p.text,style:const TextStyle(fontSize:14,height:1.55,color:Color(0xFFF0EAF8))),const SizedBox(height:13),_tag('# '+p.topic,AppTheme.muted),const SizedBox(height:13),const Divider(height:1),const SizedBox(height:5),
   Row(children:[_action(liked?Icons.favorite:Icons.favorite_border,likes.toString(),liked?const Color(0xFFFF83A8):AppTheme.muted,(){final n=!liked;setState((){liked=n;likes+=n?1:-1;});widget.onLike?.call(n);}),const SizedBox(width:24),_action(Icons.chat_bubble_outline,commentsCount.toString(),AppTheme.muted,_comments),const SizedBox(width:24),_action(Icons.repeat_rounded,'Share',AppTheme.muted,(){}),const Spacer(),const Icon(Icons.visibility_outlined,size:15,color:AppTheme.muted),const SizedBox(width:5),const Text('Public',style:TextStyle(color:AppTheme.muted,fontSize:10))])
  ]));
 }
 Widget _tag(String t,Color c)=>Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:c.withValues(alpha:.12),borderRadius:BorderRadius.circular(20)),child:Text(t,style:TextStyle(color:c,fontSize:9,fontWeight:FontWeight.w800,letterSpacing:.4)));
 Widget _action(IconData i,String l,Color c,VoidCallback f)=>InkWell(onTap:f,borderRadius:BorderRadius.circular(12),child:Padding(padding:const EdgeInsets.symmetric(vertical:7),child:Row(children:[Icon(i,size:17,color:c),const SizedBox(width:6),Text(l,style:TextStyle(color:c,fontSize:11,fontWeight:FontWeight.w600))])));
}