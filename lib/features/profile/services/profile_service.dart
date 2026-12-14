import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/body_profile.dart';

class ProfileValidationException implements Exception {
  const ProfileValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ProfileService {
  const ProfileService(this._apiClient);

  static const String _storageKey = 'sehatyuk_body_profile_v3';

  final ApiClient _apiClient;

  static void validate(BodyProfile profile) {
    if (profile.tinggiBadanCm < 100 || profile.tinggiBadanCm > 250) {
      throw const ProfileValidationException(
        'Tinggi badan harus berada di rentang 100–250 cm.',
      );
    }
    if (profile.beratBadanKg < 25 || profile.beratBadanKg > 250) {
      throw const ProfileValidationException(
        'Berat badan harus berada di rentang 25–250 kg.',
      );
    }
    if (profile.targetBeratKg < 25 || profile.targetBeratKg > 250) {
      throw const ProfileValidationException(
        'Target berat badan harus berada di rentang 25–250 kg.',
      );
    }
    if (profile.usia < 12 || profile.usia > 100) {
      throw const ProfileValidationException(
        'Usia harus berada di rentang 12–100 tahun.',
      );
    }
    if (profile.budgetHarianDefault < 0) {
      throw const ProfileValidationException(
        'Anggaran harian default tidak boleh negatif.',
      );
    }
    for (final String slug in profile.alatMasak) {
      if (!MasterSlugs.validToolSlugs.contains(slug)) {
        throw ProfileValidationException(
          'Alat masak "$slug" tidak valid. Pilih dari daftar Master Slug baku.',
        );
      }
    }
  }

  Future<BodyProfile> loadProfile({bool isAuthenticated = false}) async {
    if (isAuthenticated) {
      try {
        final Map<String, dynamic> response = await _apiClient.get(
          '/profile',
          requiresAuth: true,
        );
        final Object? data = response['data'];
        if (data is Map<String, dynamic>) {
          final BodyProfile remote =
              BodyProfile.fromJson(data, isLocalOnly: false);
          await _saveLocal(remote);
          return remote;
        }
      } on ApiException catch (error) {
        if (error.statusCode != 404 && error.statusCode != null) {
          rethrow;
        }
      }
    }

    return _loadLocal();
  }

  Future<BodyProfile> saveProfile({
    required BodyProfile profile,
    bool isAuthenticated = false,
  }) async {
    validate(profile);

    if (isAuthenticated) {
      try {
        final Map<String, dynamic> response = await _apiClient.put(
          '/profile',
          body: profile.toJson(),
          requiresAuth: true,
        );
        final Object? data = response['data'];
        if (data is Map<String, dynamic>) {
          final BodyProfile remote =
              BodyProfile.fromJson(data, isLocalOnly: false);
          await _saveLocal(remote);
          return remote;
        }
      } on ApiException catch (error) {
        if (error.statusCode != 404 && error.statusCode != null) {
          rethrow;
        }
      }
    }

    final BodyProfile local = profile.copyWith(isLocalOnly: true);
    await _saveLocal(local);
    return local;
  }

  Future<BodyProfile> _loadLocal() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) {
      return BodyProfile.defaults();
    }

    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return BodyProfile.fromJson(decoded, isLocalOnly: true);
      }
    } on FormatException {
      return BodyProfile.defaults();
    }

    return BodyProfile.defaults();
  }

  Future<void> _saveLocal(BodyProfile profile) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(profile.toJson()));
  }
}
