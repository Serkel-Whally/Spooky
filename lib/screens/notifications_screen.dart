import 'package:flutter/material.dart';
import '../services/social_service.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
 const NotificationsScreen({super.key});
 @override State<NotificationsScreen> createState()=>_NotificationsScreenState();
}
class _NotificationsScreenState extends State<NotificationsScreen>{
 List<Map<String,dynamic>> _items=[];
 bool _loading=true;
 String? _error;
 @override void initState(){super.initState();_load();}
 Future<void> _load()async{
  setState(()=>_loading=true);
  try{final items=await SocialService.instance.getNotifications();if(mounted)setState(()=>_items=items);}
  catch(e){if(mounted)setState(()=>_error=SocialService.readableError(e));}
  finally{if(mounted)setState(()=>_loading=false);}
 }
 Future<void> _markRead(Map<String,dynamic> item)async{
  final id=item['id']?.toString();if(id==null||item['read_at']!=null)return;
  try{await SocialService.instance.markNotificationRead(id);if(mounted)setState(()=>item['read_at']=DateTime.now().toIso8601String());}
  catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(SocialService.readableError(e))));}
 }
 String _time(dynamic value){
  final date=DateTime.tryParse(value?.toString()??'')?.toLocal();if(date==null)return '';
  final d=DateTime.now().difference(date);if(d.inMinutes<1)return 'now';if(d.inMinutes<60)return '${d.inMinutes}m';if(d.inHours<24)return '${d.inHours}h';if(d.inDays<7)return '${d.inDays}d';return '${date.day}/${date.month}';
 }
 IconData _icon(String type)=>switch(type){'community_join'=>Icons.person_add_alt_1_rounded,'community_post'=>Icons.forum_outlined,'community_moderator'=>Icons.shield_outlined,_=>Icons.notifications_none_rounded};
 Color _color(String type)=>switch(type){'community_join'=>const Color(0xFF79B9A2),'community_post'=>AppTheme.lavender,'community_moderator'=>const Color(0xFFE0B66D),_=>AppTheme.muted};
 @override Widget build(BuildContext context)=>Scaffold(body:RefreshIndicator(color:AppTheme.lavender,onRefresh:_load,child:ListView(padding:const EdgeInsets.fromLTRB(20,14,20,28),children:[
  Row(children:[const Expanded(child:Text('Your activity',style:TextStyle(fontSize:25,fontWeight:FontWeight.w900,letterSpacing:-.7))),IconButton(onPressed:_load,icon:const Icon(Icons.refresh_rounded,color:AppTheme.muted))]),
  const SizedBox(height:5),const Text('The little things happening around you.',style:TextStyle(color:AppTheme.muted,fontSize:12)),
  const SizedBox(height:22),
  if(_loading&&_items.isEmpty)const Padding(padding:EdgeInsets.all(30),child:Center(child:CircularProgressIndicator(color:AppTheme.lavender)))
  else if(_error!=null&&_items.isEmpty) _empty(Icons.cloud_off_outlined,'Activity could not load',_error!)
  else if(_items.isEmpty)_empty(Icons.notifications_none_rounded,'It’s quiet for now','When something happens in your communities, you’ll find it here.')
  else ..._items.map((item){
   final type=item['notification_type']?.toString()??'',color=_color(type),unread=item['read_at']==null;
   return InkWell(onTap:()=>_markRead(item),borderRadius:BorderRadius.circular(17),child:Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:unread?AppTheme.surfaceRaised:AppTheme.surface,borderRadius:BorderRadius.circular(17),border:Border.all(color:unread?AppTheme.violet.withValues(alpha:.45):AppTheme.line)),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
    CircleAvatar(backgroundColor:color.withValues(alpha:.16),child:Icon(_icon(type),color:color,size:19)),
    const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Row(children:[Expanded(child:Text(item['title']?.toString()??'Activity',style:const TextStyle(fontWeight:FontWeight.w800,fontSize:12))),Text(_time(item['created_at']),style:const TextStyle(color:AppTheme.muted,fontSize:10))]),
     const SizedBox(height:4),Text(item['body']?.toString()??'',style:const TextStyle(color:AppTheme.muted,fontSize:11,height:1.4)),
     if(item['community_name']!=null)...[const SizedBox(height:5),Text(item['community_name'].toString(),style:const TextStyle(color:AppTheme.lavender,fontSize:10,fontWeight:FontWeight.w800))],
    ])),
    if(unread)Container(width:7,height:7,margin:const EdgeInsets.only(left:8,top:5),decoration:const BoxDecoration(color:AppTheme.lavender,shape:BoxShape.circle)),
   ])));
  })
 ])));
 Widget _empty(IconData icon,String title,String message)=>Padding(padding:const EdgeInsets.symmetric(vertical:42,horizontal:18),child:Column(children:[Icon(icon,size:36,color:AppTheme.lavender),const SizedBox(height:12),Text(title,style:const TextStyle(fontSize:15,fontWeight:FontWeight.w800)),const SizedBox(height:6),Text(message,textAlign:TextAlign.center,style:const TextStyle(color:AppTheme.muted,fontSize:12,height:1.4))]));
}
