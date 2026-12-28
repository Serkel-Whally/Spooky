class SpookyPost {
  const SpookyPost({
    required this.id,
    required this.username,
    required this.handle,
    required this.time,
    required this.text,
    required this.topic,
    required this.replies,
    required this.reactions,
    this.isConfession = false,
    this.isLiked = false,
    this.avatar = 0,
  });

  final String id;
  final String username;
  final String handle;
  final String time;
  final String text;
  final String topic;
  final int replies;
  final int reactions;
  final bool isConfession;
  final bool isLiked;
  final int avatar;

  SpookyPost copyWith({bool? isLiked, int? reactions}) => SpookyPost(
    id: id, username: username, handle: handle, time: time, text: text,
    topic: topic, replies: replies, reactions: reactions ?? this.reactions,
    isConfession: isConfession, isLiked: isLiked ?? this.isLiked, avatar: avatar,
  );
}
