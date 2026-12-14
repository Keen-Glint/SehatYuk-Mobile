import '../constants/master_slugs.dart';

/// Utilitas rumus gizi edukatif & konversi visual gula sesuai BRD SehatYuk v3.0.
/// Non-diagnostik: hanya untuk edukasi gizi & perencanaan pola makan harian.
class NutritionTargets {
  const NutritionTargets({
    required this.imt,
    required this.kategoriImt,
    required this.saranTujuanDiet,
    required this.bbIdealMinKg,
    required this.bbIdealMaxKg,
    required this.bmrKkal,
    required this.tdeeKkal,
    required this.targetKaloriKkal,
    required this.targetProteinGram,
    required this.batasGulaGram,
    required this.targetAirMl,
  });

  final double imt;
  final String kategoriImt;
  final String saranTujuanDiet; // 'turun_bb' | 'jaga_bb' | 'naik_bb'
  final double bbIdealMinKg;
  final double bbIdealMaxKg;
  final int bmrKkal;
  final int tdeeKkal;
  final int targetKaloriKkal;
  final int targetProteinGram;
  final int batasGulaGram;
  final int targetAirMl;

  double get batasGulaSdt =>
      NutritionCalculator.gramsToTeaspoons(batasGulaGram.toDouble());
}

class NutritionCalculator {
  const NutritionCalculator._();

  /// Konversi visual gula: 1 sendok teh (sdt) ≈ 4 gram gula.
  static double gramsToTeaspoons(double grams) {
    return double.parse(
      (grams / MasterSlugs.gramsPerTeaspoon).toStringAsFixed(2),
    );
  }

  static String formatSugarWithTeaspoons(double grams) {
    final String gramStr =
        grams % 1 == 0 ? grams.toInt().toString() : grams.toStringAsFixed(1);
    final double sdt = grams / MasterSlugs.gramsPerTeaspoon;
    final String sdtStr =
        sdt % 1 == 0 ? sdt.toInt().toString() : sdt.toStringAsFixed(1);
    return '$gramStr g (≈ $sdtStr sdt)';
  }

  /// Klasifikasi indikator gula per porsi menu (BRD v3.0):
  /// - 'rendah' (Hijau): <= 5 g
  /// - 'sedang' (Kuning): > 5 g dan <= 15 g
  /// - 'tinggi' (Merah): > 15 g
  static String resolveSugarLevel(double gulaGram) {
    if (gulaGram <= 5.0) return 'rendah';
    if (gulaGram <= 15.0) return 'sedang';
    return 'tinggi';
  }

  static String sugarLevelLabel(String level) => switch (level) {
        'rendah' => 'Rendah Gula',
        'sedang' => 'Gula Sedang',
        'tinggi' => 'Tinggi Gula',
        _ => 'Gula Terpantau',
      };

  /// Kalkulasi proporsi tubuh ideal (IMT Kemenkes RI), TDEE Mifflin-St Jeor,
  /// target kalori, protein, batas gula harian, dan target air minum.
  static NutritionTargets calculate({
    required double tinggiBadanCm,
    required double beratBadanKg,
    required int usia,
    required String jenisKelamin, // 'pria' | 'wanita'
    required String levelAktivitas, // 'ringan' | 'sedang' | 'aktif'
    required String tujuanDiet, // 'turun_bb' | 'jaga_bb' | 'naik_bb'
  }) {
    final double tbMeter = tinggiBadanCm > 0 ? tinggiBadanCm / 100.0 : 1.65;
    final double tbSquared = tbMeter * tbMeter;
    final double imtRaw = beratBadanKg / tbSquared;
    final double imt = double.parse(imtRaw.toStringAsFixed(1));

    final (String kategoriImt, String saranTujuan) = switch (imt) {
      < 18.5 => ('Berat Badan Kurang', 'naik_bb'),
      <= 25.0 => ('Berat Badan Normal / Ideal', 'jaga_bb'),
      <= 27.0 => ('Kelebihan Berat Badan Ringan', 'turun_bb'),
      _ => ('Kelebihan Berat Badan Tingkat Berat', 'turun_bb'),
    };

    final double bbIdealMin =
        double.parse((18.5 * tbSquared).toStringAsFixed(1));
    final double bbIdealMax =
        double.parse((24.9 * tbSquared).toStringAsFixed(1));

    final bool isPria = jenisKelamin.toLowerCase() == 'pria';
    final double bmrRaw = (10 * beratBadanKg) +
        (6.25 * tinggiBadanCm) -
        (5 * usia) +
        (isPria ? 5 : -161);
    final int bmr = bmrRaw.round();

    final double activityFactor = switch (levelAktivitas) {
      'aktif' => 1.55,
      'sedang' => 1.375,
      _ => 1.2,
    };
    final int tdee = (bmrRaw * activityFactor).round();

    final int minHealthyCalories = isPria ? 1500 : 1200;
    final int targetKalori = switch (tujuanDiet) {
      'turun_bb' =>
        (tdee - 400) < minHealthyCalories ? minHealthyCalories : (tdee - 400),
      'naik_bb' => tdee + 300,
      _ => tdee,
    };

    final double proteinFactor = switch (tujuanDiet) {
      'turun_bb' => 1.4,
      'naik_bb' => 1.6,
      _ => 1.2,
    };
    final int targetProtein = (beratBadanKg * proteinFactor).round();

    // BRD v3.0: turun_bb maks 25 g/hari (≈ 6 sdt), jaga_bb & naik_bb maks 50 g/hari (optimal 36–50 g)
    final int batasGula = tujuanDiet == 'turun_bb' ? 25 : 50;

    // BRD v3.0: pembulatan_100(BB_kg * 35 ml)
    final int targetAir = ((beratBadanKg * 35.0) / 100.0).round() * 100;

    return NutritionTargets(
      imt: imt,
      kategoriImt: kategoriImt,
      saranTujuanDiet: saranTujuan,
      bbIdealMinKg: bbIdealMin,
      bbIdealMaxKg: bbIdealMax,
      bmrKkal: bmr,
      tdeeKkal: tdee,
      targetKaloriKkal: targetKalori,
      targetProteinGram: targetProtein,
      batasGulaGram: batasGula,
      targetAirMl: targetAir < 1000 ? 1000 : targetAir,
    );
  }
}
