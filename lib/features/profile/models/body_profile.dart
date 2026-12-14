import '../../../core/utils/nutrition_utils.dart';

class BodyProfile {
  const BodyProfile({
    required this.tinggiBadanCm,
    required this.beratBadanKg,
    required this.targetBeratKg,
    required this.usia,
    required this.jenisKelamin,
    required this.levelAktivitas,
    required this.tujuanDiet,
    required this.alatMasak,
    required this.budgetHarianDefault,
    required this.targetTidurJam,
    this.isLocalOnly = true,
  });

  final double tinggiBadanCm;
  final double beratBadanKg;
  final double targetBeratKg;
  final int usia;
  final String jenisKelamin; // 'pria' | 'wanita'
  final String levelAktivitas; // 'ringan' | 'sedang' | 'aktif'
  final String tujuanDiet; // 'turun_bb' | 'jaga_bb' | 'naik_bb'
  final List<String> alatMasak;
  final int budgetHarianDefault;
  final double targetTidurJam;
  final bool isLocalOnly;

  NutritionTargets get targets => NutritionCalculator.calculate(
        tinggiBadanCm: tinggiBadanCm,
        beratBadanKg: beratBadanKg,
        usia: usia,
        jenisKelamin: jenisKelamin,
        levelAktivitas: levelAktivitas,
        tujuanDiet: tujuanDiet,
      );

  factory BodyProfile.defaults() {
    return const BodyProfile(
      tinggiBadanCm: 168.0,
      beratBadanKg: 65.0,
      targetBeratKg: 60.0,
      usia: 22,
      jenisKelamin: 'pria',
      levelAktivitas: 'sedang',
      tujuanDiet: 'jaga_bb',
      alatMasak: <String>['rice_cooker'],
      budgetHarianDefault: 25000,
      targetTidurJam: 7.5,
      isLocalOnly: true,
    );
  }

  BodyProfile copyWith({
    double? tinggiBadanCm,
    double? beratBadanKg,
    double? targetBeratKg,
    int? usia,
    String? jenisKelamin,
    String? levelAktivitas,
    String? tujuanDiet,
    List<String>? alatMasak,
    int? budgetHarianDefault,
    double? targetTidurJam,
    bool? isLocalOnly,
  }) {
    return BodyProfile(
      tinggiBadanCm: tinggiBadanCm ?? this.tinggiBadanCm,
      beratBadanKg: beratBadanKg ?? this.beratBadanKg,
      targetBeratKg: targetBeratKg ?? this.targetBeratKg,
      usia: usia ?? this.usia,
      jenisKelamin: jenisKelamin ?? this.jenisKelamin,
      levelAktivitas: levelAktivitas ?? this.levelAktivitas,
      tujuanDiet: tujuanDiet ?? this.tujuanDiet,
      alatMasak: alatMasak ?? this.alatMasak,
      budgetHarianDefault: budgetHarianDefault ?? this.budgetHarianDefault,
      targetTidurJam: targetTidurJam ?? this.targetTidurJam,
      isLocalOnly: isLocalOnly ?? this.isLocalOnly,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'tinggi_badan_cm': tinggiBadanCm,
        'berat_badan_kg': beratBadanKg,
        'target_berat_kg': targetBeratKg,
        'usia': usia,
        'jenis_kelamin': jenisKelamin,
        'level_aktivitas': levelAktivitas,
        'tujuan_diet': tujuanDiet,
        'alat_masak': alatMasak,
        'budget_harian_default': budgetHarianDefault,
        'target_tidur_jam': targetTidurJam,
      };

  factory BodyProfile.fromJson(
    Map<String, dynamic> json, {
    bool isLocalOnly = false,
  }) {
    final List<String> tools = json['alat_masak'] is List<dynamic>
        ? (json['alat_masak'] as List<dynamic>)
            .whereType<String>()
            .toList(growable: false)
        : const <String>['rice_cooker'];

    return BodyProfile(
      tinggiBadanCm: _asDouble(json['tinggi_badan_cm'], fallback: 168.0),
      beratBadanKg: _asDouble(json['berat_badan_kg'], fallback: 65.0),
      targetBeratKg: _asDouble(json['target_berat_kg'], fallback: 60.0),
      usia: _asInt(json['usia'], fallback: 22),
      jenisKelamin: (json['jenis_kelamin'] as String?)?.trim() ?? 'pria',
      levelAktivitas: (json['level_aktivitas'] as String?)?.trim() ?? 'sedang',
      tujuanDiet: (json['tujuan_diet'] as String?)?.trim() ?? 'jaga_bb',
      alatMasak: tools,
      budgetHarianDefault:
          _asInt(json['budget_harian_default'], fallback: 25000),
      targetTidurJam: _asDouble(json['target_tidur_jam'], fallback: 7.5),
      isLocalOnly: isLocalOnly,
    );
  }

  static int _asInt(Object? value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static double _asDouble(Object? value, {required double fallback}) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }
}
