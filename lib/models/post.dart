class SpookyPost {
  const SpookyPost({required this.id, required this.username, required this.handle, required this.time, required this.text, required this.topic, required this.replies, required this.reactions, this.authorId = '', this.isConfession = false, this.isLiked = false, this.isFollowing = false, this.isMine = false, this.avatar = 0});
  final String id;
  final String authorId;
  final String username;
  final String handle;
  final String time;
  final String text;
  final String topic;
  final int replies;
  final int reactions;
  final bool isConfession;
  final bool isLiked;
  final bool isFollowing;
  final bool isMine;
  final int avatar;
  factory SpookyPost.fromJson(Map<String, dynamic> json) {
    final display = (json['display_name'] as String?)?.trim();
    return SpookyPost(id: json['id']?.toString() ?? '', authorId: json['author_id']?.toString() ?? '',
      username: display != null && display.isNotEmpty ? display : (json['username'] as String? ?? 'unknown'),
      handle: '@' + (json['username']?.toString() ?? 'unknown'),
      time: _relativeTime(DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal()),
      text: json['body']?.toString() ?? '', topic: json['topic']?.toString() ?? 'General',
      replies: _toInt(json['comment_count']), reactions: _toInt(json['reaction_count']),
      isConfession: json['is_confession'] == true, isLiked: json['is_reacted'] == true,
      isFollowing: json['is_following'] == true, isMine: json['is_mine'] == true);
  }
  static int _toInt(dynamic value) => value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
  static String _relativeTime(DateTime? date) {
    if (date == null) return 'just now';
    final difference = DateTime.now().difference(date);
    if (difference.inMinutes < 1) return 'just now';
    if (difference.inMinutes < 60) return difference.inMinutes.toString() + 'm ago';
    if (difference.inHours < 24) return difference.inHours.toString() + 'h ago';
    if (difference.inDays < 7) return difference.inDays.toString() + 'd ago';
    return date.day.toString() + '/' + date.month.toString() + '/' + date.year.toString();
  }
  SpookyPost copyWith({bool? isLiked, int? reactions, int? replies}) => SpookyPost(
    id: id, authorId: authorId, username: username, handle: handle, time: time, text: text, topic: topic,
    replies: replies ?? this.replies, reactions: reactions ?? this.reactions, isConfession: isConfession,
    isLiked: isLiked ?? this.isLiked, isFollowing: isFollowing, isMine: isMine, avatar: avatar);
}
