import 'dart:convert';
import 'dart:typed_data';

/// The user's profile, created at the end of onboarding.
/// Mirrors `profiles` in .brain/SCHEMA.md (photo becomes avatar_url later).
class UserProfile {
  const UserProfile({
    required this.displayName,
    required this.username,
    required this.interests,
    required this.termsAcceptedAt,
    this.photo,
  });

  final String displayName;
  final String username;
  final List<String> interests;
  final DateTime termsAcceptedAt;

  /// Small JPEG picked from the gallery (kept on-device until Storage exists).
  final Uint8List? photo;

  UserProfile copyWith({
    String? displayName,
    String? username,
    List<String>? interests,
    Uint8List? photo,
    bool clearPhoto = false,
  }) =>
      UserProfile(
        displayName: displayName ?? this.displayName,
        username: username ?? this.username,
        interests: interests ?? this.interests,
        termsAcceptedAt: termsAcceptedAt,
        photo: clearPhoto ? null : (photo ?? this.photo),
      );

  String get firstName => displayName.trim().split(RegExp(r'\s+')).first;

  Map<String, Object?> toJson() => {
        'displayName': displayName,
        'username': username,
        'interests': interests,
        'termsAcceptedAt': termsAcceptedAt.toUtc().toIso8601String(),
        'photo': photo == null ? null : base64Encode(photo!),
      };

  factory UserProfile.fromJson(Map<String, Object?> json) => UserProfile(
        displayName: json['displayName']! as String,
        username: json['username']! as String,
        interests: (json['interests']! as List).cast<String>(),
        termsAcceptedAt: DateTime.parse(json['termsAcceptedAt']! as String),
        photo: json['photo'] == null ? null : base64Decode(json['photo']! as String),
      );
}
