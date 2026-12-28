class SpookyProfile {
  const SpookyProfile({required this.userId, required this.username, required this.displayName, required this.bio, required this.avatarKey});
  final String userId;
  final String username;
  final String displayName;
  final String bio;
  final String avatarKey;

  factory SpookyProfile.fromJson(Map<String, dynamic> json) => SpookyProfile(
    userId: json['user_id']?.toString() ?? '',
    username: json['username']?.toString() ?? 'spooky_member',
    displayName: json['display_name']?.toString() ?? '',
    bio: json['bio']?.toString() ?? '',
    avatarKey: json['avatar_key']?.toString() ?? 'ghost_default',
  );
}