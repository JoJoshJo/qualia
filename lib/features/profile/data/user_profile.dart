import 'dart:convert';
import 'dart:typed_data';

import '../../admin/data/roles.dart';

/// The user's profile, created at the end of onboarding.
/// Mirrors `profiles` in .brain/SCHEMA.md (photo becomes avatar_url later).
class UserProfile {
  const UserProfile({
    required this.displayName,
    required this.username,
    required this.interests,
    required this.termsAcceptedAt,
    this.photo,
    this.role = UserRole.user,
  });

  final String displayName;
  final String username;
  final List<String> interests;
  final DateTime termsAcceptedAt;

  /// Small JPEG picked from the gallery (kept on-device until Storage exists).
  final Uint8List? photo;

  /// Mock role until the backend sets it (`profiles.role`).
  final UserRole role;

  UserProfile copyWith({
    String? displayName,
    String? username,
    List<String>? interests,
    Uint8List? photo,
    bool clearPhoto = false,
    UserRole? role,
  }) =>
      UserProfile(
        displayName: displayName ?? this.displayName,
        username: username ?? this.username,
        interests: interests ?? this.interests,
        termsAcceptedAt: termsAcceptedAt,
        photo: clearPhoto ? null : (photo ?? this.photo),
        role: role ?? this.role,
      );

  String get firstName => displayName.trim().split(RegExp(r'\s+')).first;

  Map<String, Object?> toJson() => {
        'displayName': displayName,
        'username': username,
        'interests': interests,
        'termsAcceptedAt': termsAcceptedAt.toUtc().toIso8601String(),
        'photo': photo == null ? null : base64Encode(photo!),
        'role': role.name,
      };

  factory UserProfile.fromJson(Map<String, Object?> json) => UserProfile(
        displayName: json['displayName']! as String,
        username: json['username']! as String,
        interests: (json['interests']! as List).cast<String>(),
        termsAcceptedAt: DateTime.parse(json['termsAcceptedAt']! as String),
        photo: json['photo'] == null ? null : base64Decode(json['photo']! as String),
        role: UserRole.byName(json['role'] as String?),
      );
}
