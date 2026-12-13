class UserProfile {
  const UserProfile({
    required this.targetAirMl,
    required this.targetTidurJam,
    required this.budgetHarianDefault,
    required this.alatMasak,
  });

  final int targetAirMl;
  final double targetTidurJam;
  final int budgetHarianDefault;
  final List<String> alatMasak;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final Object? rawTools = json['alat_masak'];
    final List<String> tools = rawTools is List<dynamic>
        ? rawTools.whereType<String>().toList(growable: false)
        : const <String>[];

    return UserProfile(
      targetAirMl: _parseInt(json['target_air_ml'], fallback: 2000),
      targetTidurJam: _parseDouble(json['target_tidur_jam'], fallback: 7.5),
      budgetHarianDefault: _parseInt(
        json['budget_harian_default'],
        fallback: 25000,
      ),
      alatMasak: tools,
    );
  }

  static int _parseInt(Object? value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static double _parseDouble(Object? value, {required double fallback}) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.profile,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final UserProfile? profile;

  bool get isAdmin => role == 'admin';

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final Object? rawProfile = json['profile'];
    return AuthUser(
      id: UserProfile._parseInt(json['id'], fallback: 0),
      name: (json['name'] as String?)?.trim() ?? '',
      email: (json['email'] as String?)?.trim() ?? '',
      role: (json['role'] as String?)?.trim() ?? 'user',
      profile: rawProfile is Map<String, dynamic>
          ? UserProfile.fromJson(rawProfile)
          : null,
    );
  }
}

class AuthLoginResult {
  const AuthLoginResult({
    required this.token,
    required this.user,
  });

  final String token;
  final AuthUser user;
}
