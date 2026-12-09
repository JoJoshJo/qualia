enum SignInMethod { apple, google, email }

/// The signed-in account (auth.users in Supabase later).
class AppUser {
  const AppUser({required this.id, required this.method, this.email});

  final String id;
  final SignInMethod method;
  final String? email;

  Map<String, Object?> toJson() => {'id': id, 'method': method.name, 'email': email};

  factory AppUser.fromJson(Map<String, Object?> json) => AppUser(
        id: json['id']! as String,
        method: SignInMethod.values.byName(json['method']! as String),
        email: json['email'] as String?,
      );
}
