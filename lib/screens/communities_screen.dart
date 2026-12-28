import 'package:flutter/material.dart';
import '../models/post.dart';
import '../services/social_service.dart';
import '../theme/app_theme.dart';
import '../widgets/post_card.dart';

class CommunitiesScreen extends StatefulWidget {
 const CommunitiesScreen({super.key});
 @override State<CommunitiesScreen> createState()=>_CommunitiesScreenState();
}
class _CommunitiesScreenState extends State<CommunitiesScreen>{
 final _search=TextEditingController();
 List<Map<String,dynamic>> _communities=[];
 bool _loading=true,_creating=false;
 String? _error;
 @override void initState(){super.initState();_load();}
 @override void dispose(){_search.dispose();super.dispose();}
 Future<void> _load()async{setState(()=>_loading=true);try{final rows=await SocialService.instance.getCommunities(query:_search.text);if(mounted)setState((){_communities=rows;_error=null;});}catch(e){if(mounted)setState(()=>_error=SocialService.readableError(e));}finally{if(mounted)setState(()=>_loading=false);}}
 Future<void> _create()async{
  final name=TextEditingController(),description=TextEditingController();
  String category='Life';
  final result=await showModalBottomSheet<Map<String,String>>(context:context,isScrollControlled:true,backgroundColor:AppTheme.surfaceRaised,builder:(ctx)=>StatefulBuilder(builder:(ctx,setSheet)=>Padding(padding:EdgeInsets.fromLTRB(20,20,20,MediaQuery.of(ctx).viewInsets.bottom+20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
   const Text('Create your corner',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900)),const SizedBox(height:6),const Text('Give people a place to gather around something they care about.',style:TextStyle(color:AppTheme.muted,fontSize:12)),
   const SizedBox(height:18),TextField(controller:name,maxLength:60,decoration:const InputDecoration(labelText:'Community name',hintText:'e.g. Midnight Minds')),
   const SizedBox(height:10),TextField(controller:description,maxLength:280,maxLines:3,decoration:const InputDecoration(labelText:'What is this community about?',hintText:'Set the tone for your corner…')),
   const SizedBox(height:10),DropdownButtonFormField<String>(value:category,decoration:const InputDecoration(labelText:'Category'),items:['Life','Creativity','Relationships','Personal growth','Technology','Entertainment','Confessions','General'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setSheet(()=>category=v??category)),
   const SizedBox(height:16),SizedBox(width:double.infinity,child:FilledButton(onPressed:()=>Navigator.pop(ctx,{'name':name.text.trim(),'description':description.text.trim(),'category':category}),child:const Text('Create community'))),
  ]))));
  if(result==null)return;
  final title=result['name']??'';
  final slug=title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'),'-').replaceAll(RegExp(r'^-+|-+$'),'');
  if(title.length<3||slug.length<3){_message('Community names need at least 3 letters or numbers.');return;}
  setState(()=>_creating=true);
  try{final community=await SocialService.instance.createCommunity(name:title,slug:slug,description:result['description']??'',category:result['category']??'General');if(!mounted)return;_message('Your community is live.');await _load();if(!mounted)return;Navigator.of(context).push(MaterialPageRoute(builder:(_)=>CommunityDetailScreen(community:community)));}
  catch(e){if(mounted)_message(SocialService.readableError(e));}
  finally{if(mounted)setState(()=>_creating=false);}
 }
 void _message(String value)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Communities',style:TextStyle(fontWeight:FontWeight.w900)),actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh_rounded))]),body:RefreshIndicator(color:AppTheme.lavender,onRefresh:_load,child:ListView(padding:const EdgeInsets.fromLTRB(20,8,20,28),children:[
  Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF3B2856),Color(0xFF21192F)]),borderRadius:BorderRadius.circular(22),border:Border.all(color:AppTheme.line)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.diversity_3_rounded,color:AppTheme.lavender,size:27),SizedBox(height:13),Text('Find your people.',style:TextStyle(fontSize:23,fontWeight:FontWeight.w900,letterSpacing:-.6)),SizedBox(height:5),Text('Small corners of the internet for the things that matter to you.',style:TextStyle(color:AppTheme.muted,fontSize:12,height:1.45))])),
  const SizedBox(height:18),Row(children:[Expanded(child:TextField(controller:_search,onChanged:(_)=>_load(),decoration:const InputDecoration(prefixIcon:Icon(Icons.search_rounded),hintText:'Search communities'))),const SizedBox(width:9),IconButton.filled(onPressed:_creating?null:_create,icon:const Icon(Icons.add_rounded),tooltip:'Create community')]),
  const SizedBox(height:18),Row(children:[const Expanded(child:Text('COMMUNITIES TO EXPLORE',style:TextStyle(color:AppTheme.muted,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2))),Text('${_communities.length} found',style:const TextStyle(color:AppTheme.muted,fontSize:10))]),
  const SizedBox(height:10),
  if(_loading&&_communities.isEmpty)const Padding(padding:EdgeInsets.all(30),child:Center(child:CircularProgressIndicator(color:AppTheme.lavender)))
  else if(_error!=null&&_communities.isEmpty)_empty(Icons.cloud_off_outlined,'Could not load communities',_error!)
  else if(_communities.isEmpty)_empty(Icons.explore_outlined,'No communities yet','Be the first to create a place for your people.')
  else ..._communities.map(_communityCard),
 ])));
 Widget _communityCard(Map<String,dynamic> c){
  const icons={'Life':Icons.nightlife_outlined,'Creativity':Icons.palette_outlined,'Relationships':Icons.favorite_border,'Personal growth':Icons.spa_outlined,'Technology':Icons.memory_rounded,'Entertainment':Icons.movie_outlined,'Confessions':Icons.masks_outlined};
  final category=c['category']?.toString()??'General';
  return Container(margin:const EdgeInsets.only(bottom:10),decoration:BoxDecoration(color:AppTheme.surface,borderRadius:BorderRadius.circular(19),border:Border.all(color:AppTheme.line)),child:InkWell(borderRadius:BorderRadius.circular(19),onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>CommunityDetailScreen(community:c))),child:Padding(padding:const EdgeInsets.all(14),child:Row(children:[
   Container(width:48,height:48,decoration:BoxDecoration(color:AppTheme.violet.withValues(alpha:.2),borderRadius:BorderRadius.circular(15)),child:Icon(icons[category]??Icons.forum_outlined,color:AppTheme.lavender,size:23)),
   const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(c['name']?.toString()??'Community',style:const TextStyle(fontSize:14,fontWeight:FontWeight.w800)),const SizedBox(height:3),Text(c['description']?.toString().isNotEmpty==true?c['description'].toString():category, maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:AppTheme.muted,fontSize:11,height:1.35)),const SizedBox(height:6),Text('${c['member_count']??0} members  ·  $category',style:const TextStyle(color:AppTheme.muted,fontSize:10))])),
   const SizedBox(width:6),Icon(c['is_member']==true?Icons.check_circle_rounded:Icons.chevron_right_rounded,color:c['is_member']==true?AppTheme.lavender:AppTheme.muted,size:19)
  ]))));
 }
 Widget _empty(IconData icon,String title,String message)=>Padding(padding:const EdgeInsets.symmetric(vertical:38,horizontal:18),child:Column(children:[Icon(icon,size:34,color:AppTheme.lavender),const SizedBox(height:12),Text(title,style:const TextStyle(fontSize:15,fontWeight:FontWeight.w800)),const SizedBox(height:6),Text(message,textAlign:TextAlign.center,style:const TextStyle(color:AppTheme.muted,fontSize:12))]));
}

class CommunityDetailScreen extends StatefulWidget {
 const CommunityDetailScreen({super.key,required this.community});
 final Map<String,dynamic> community;
 @override State<CommunityDetailScreen> createState()=>_CommunityDetailScreenState();
}
class _CommunityDetailScreenState extends State<CommunityDetailScreen>{
 late Map<String,dynamic> community=Map<String,dynamic>.from(widget.community);
 List<SpookyPost> posts=[];
 bool loading=true,busy=false;
 String? error;
 String get id=>community['id']?.toString()??'';
 @override void initState(){super.initState();_load();}
 Future<void> _load()async{setState(()=>loading=true);try{final rows=await SocialService.instance.getCommunityPosts(id);if(mounted)setState((){posts=rows;error=null;});}catch(e){if(mounted)setState(()=>error=SocialService.readableError(e));}finally{if(mounted)setState(()=>loading=false);}}
 void _message(String value)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));
 Future<void> _membership()async{if(busy)return;final joining=community['is_member']!=true;setState(()=>busy=true);try{await SocialService.instance.setCommunityMembership(id,joining);if(!mounted)return;setState((){community['is_member']=joining;if(joining)community['member_count']=((community['member_count'] as num?)?.toInt()??0)+1;else community['member_count']=((community['member_count'] as num?)?.toInt()??1)-1;});if(joining){_message('You joined the community.');await _load();}else _message('You left the community.');}catch(e){if(mounted)_message(SocialService.readableError(e));}finally{if(mounted)setState(()=>busy=false);}}
 Future<void> _showMembers()async{
  if(community['is_member']!=true)return;
  try{
   var members=await SocialService.instance.getCommunityMembers(id);
   if(!mounted)return;
   await showModalBottomSheet<void>(context:context,isScrollControlled:true,backgroundColor:AppTheme.surfaceRaised,builder:(ctx)=>StatefulBuilder(builder:(ctx,setSheet)=>SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(16,18,16,18),child:SizedBox(height:MediaQuery.of(ctx).size.height*.68,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[const Expanded(child:Text('Community members',style:TextStyle(fontSize:19,fontWeight:FontWeight.w900))),Text('${members.length} people',style:const TextStyle(color:AppTheme.muted,fontSize:11))]),
    const SizedBox(height:5),const Text('People making this corner what it is.',style:TextStyle(color:AppTheme.muted,fontSize:11)),const SizedBox(height:14),
    Expanded(child:ListView.separated(itemCount:members.length,separatorBuilder:(_,__)=>const Divider(color:AppTheme.line,height:1),itemBuilder:(ctx,i){
     final m=members[i],role=m['role']?.toString()??'member',userId=m['user_id']?.toString()??'',isSelf=userId.isEmpty||userId==community['created_by']?.toString();
     final canManage=community['my_role']=='owner'||community['my_role']=='moderator';
     final canRemove=canManage&&userId!=community['created_by']?.toString()&&(community['my_role']=='owner'?role!='owner':role=='member');
     final canSetRole=community['my_role']=='owner'&&!isSelf&&role!='owner';
     return ListTile(contentPadding:EdgeInsets.zero,leading:CircleAvatar(backgroundColor:AppTheme.violet.withValues(alpha:.2),child:Text((m['username']?.toString().isNotEmpty==true?m['username'].toString()[0]:'?').toUpperCase(),style:const TextStyle(color:AppTheme.lavender,fontWeight:FontWeight.w800))),
      title:Text(m['display_name']?.toString().isNotEmpty==true?m['display_name'].toString():'@'+(m['username']?.toString()??'member'),style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800)),
      subtitle:Text('@${m['username']??'member'} · ${role.toUpperCase()}',style:const TextStyle(color:AppTheme.muted,fontSize:10)),
      trailing:(canRemove||canSetRole)?PopupMenuButton<String>(icon:const Icon(Icons.more_horiz_rounded,color:AppTheme.muted),onSelected:(action)async{
       try{
        if(action=='remove')await SocialService.instance.removeCommunityMember(id,userId);
        if(action=='promote')await SocialService.instance.setCommunityMemberRole(id,userId,'moderator');
        if(action=='demote')await SocialService.instance.setCommunityMemberRole(id,userId,'member');
        final latest=await SocialService.instance.getCommunityMembers(id);
        setSheet(()=>members=latest);
        if(mounted)_message(action=='remove'?'Member removed.':action=='promote'?'Moderator access granted.':'Moderator access removed.');
       }catch(e){if(mounted)_message(SocialService.readableError(e));}
      },itemBuilder:(_)=>[
       if(canSetRole&&role!='moderator')const PopupMenuItem(value:'promote',child:Text('Make moderator')),
       if(canSetRole&&role=='moderator')const PopupMenuItem(value:'demote',child:Text('Remove moderator')),
       if(canRemove)const PopupMenuItem(value:'remove',child:Text('Remove from community')),
      ]):null);
    }))
   ]))))));
  }catch(e){if(mounted)_message(SocialService.readableError(e));}
 }
 Future<void> _compose()async{
  final controller=TextEditingController();String topic='General';bool confession=false;
  final value=await showModalBottomSheet<Map<String,dynamic>>(context:context,isScrollControlled:true,backgroundColor:AppTheme.surfaceRaised,builder:(ctx)=>StatefulBuilder(builder:(ctx,setSheet)=>Padding(padding:EdgeInsets.fromLTRB(18,18,18,MediaQuery.of(ctx).viewInsets.bottom+18),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
   const Text('Start a conversation',style:TextStyle(fontSize:19,fontWeight:FontWeight.w900)),const SizedBox(height:12),TextField(controller:controller,maxLength:1000,maxLines:5,decoration:const InputDecoration(hintText:'Share something with this community…')),
   const SizedBox(height:8),DropdownButtonFormField<String>(value:topic,decoration:const InputDecoration(labelText:'Topic'),items:['General','Question','Life','Creativity','Confession'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setSheet(()=>topic=v??topic)),
   SwitchListTile(contentPadding:EdgeInsets.zero,value:confession,title:const Text('Post as a confession',style:TextStyle(fontSize:13)),onChanged:(v)=>setSheet(()=>confession=v)),
   SizedBox(width:double.infinity,child:FilledButton(onPressed:()=>Navigator.pop(ctx,{'body':controller.text.trim(),'topic':topic,'confession':confession}),child:const Text('Publish conversation')))
  ]))));
  controller.dispose();if(value==null)return;if((value['body'] as String).isEmpty)return;
  try{await SocialService.instance.createCommunityPost(id,body:value['body'],topic:value['topic'],confession:value['confession']);if(mounted){_message('Your conversation is live.');await _load();}}catch(e){if(mounted)_message(SocialService.readableError(e));}
 }
 @override Widget build(BuildContext context){
  final joined=community['is_member']==true;final role=community['my_role']?.toString()??'';
  return Scaffold(appBar:AppBar(title:Text(community['name']?.toString()??'Community',style:const TextStyle(fontWeight:FontWeight.w900)),actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh_rounded))]),floatingActionButton:joined?FloatingActionButton.extended(onPressed:_compose,backgroundColor:AppTheme.violet,icon:const Icon(Icons.edit_rounded),label:const Text('Start a conversation')):null,
   body:RefreshIndicator(color:AppTheme.lavender,onRefresh:_load,child:ListView(padding:const EdgeInsets.fromLTRB(18,8,18,90),children:[
    Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF39264F),Color(0xFF211A30)]),borderRadius:BorderRadius.circular(22),border:Border.all(color:AppTheme.line)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Row(children:[Container(width:48,height:48,decoration:BoxDecoration(color:AppTheme.violet.withValues(alpha:.25),borderRadius:BorderRadius.circular(15)),child:const Icon(Icons.diversity_3_rounded,color:AppTheme.lavender,size:24)),const Spacer(),if(role=='owner')_pill('OWNER')]),
     const SizedBox(height:13),Text(community['name']?.toString()??'Community',style:const TextStyle(fontSize:22,fontWeight:FontWeight.w900,letterSpacing:-.5)),
     const SizedBox(height:6),Text(community['description']?.toString().isNotEmpty==true?community['description'].toString():'A place to connect and share.',style:const TextStyle(color:AppTheme.muted,fontSize:12,height:1.45)),
     const SizedBox(height:13),Row(children:[const Icon(Icons.people_outline_rounded,size:16,color:AppTheme.lavender),const SizedBox(width:6),Text('${community['member_count']??0} members',style:const TextStyle(color:AppTheme.muted,fontSize:11)),const SizedBox(width:12),_pill(community['category']?.toString()??'General')]),
     const SizedBox(height:14),if(joined)Row(children:[Expanded(child:OutlinedButton(onPressed:_showMembers,child:const Text('View members'))),if(role!='owner')... [const SizedBox(width:8),Expanded(child:OutlinedButton(onPressed:busy?null:_membership,child:busy?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)):const Text('Leave')))]]) else SizedBox(width:double.infinity,child:OutlinedButton(onPressed:busy?null:_membership,child:busy?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)):const Text('Join community'))),
    ])),
    const SizedBox(height:22),const Text('COMMUNITY CONVERSATIONS',style:TextStyle(color:AppTheme.muted,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2)),const SizedBox(height:10),
    if(!joined)_empty(Icons.lock_outline_rounded,'Join the conversation','Become a member to read and publish community posts.')
    else if(loading&&posts.isEmpty)const Padding(padding:EdgeInsets.all(28),child:Center(child:CircularProgressIndicator(color:AppTheme.lavender)))
    else if(error!=null&&posts.isEmpty)_empty(Icons.cloud_off_outlined,'Could not load posts',error!)
    else if(posts.isEmpty)_empty(Icons.forum_outlined,'A quiet beginning','Be the first to start a conversation here.')
    else ...posts.map((p)=>PostCard(post:p,onLike:(active)async{try{await SocialService.instance.setReaction(p.id,active);}catch(e){if(mounted)_message(SocialService.readableError(e));}}))
   ])));
 }
 Widget _pill(String value)=>Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:AppTheme.violet.withValues(alpha:.18),borderRadius:BorderRadius.circular(20)),child:Text(value.toUpperCase(),style:const TextStyle(color:AppTheme.lavender,fontSize:9,fontWeight:FontWeight.w800,letterSpacing:.5)));
 Widget _empty(IconData icon,String title,String message)=>Padding(padding:const EdgeInsets.symmetric(vertical:30,horizontal:16),child:Column(children:[Icon(icon,size:32,color:AppTheme.lavender),const SizedBox(height:10),Text(title,style:const TextStyle(fontWeight:FontWeight.w800)),const SizedBox(height:5),Text(message,textAlign:TextAlign.center,style:const TextStyle(color:AppTheme.muted,fontSize:11,height:1.4))]));
}
