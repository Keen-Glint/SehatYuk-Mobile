import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/nutrition_utils.dart';
import '../models/sugar_label_result.dart';

class SugarLabelValidationException implements Exception {
  const SugarLabelValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SugarLabelService {
  const SugarLabelService(this._apiClient);

  final ApiClient _apiClient;

  static void validate({
    required String namaProduk,
    required double gulaPerSajianGram,
    required double jumlahSajian,
    required int kaloriPerSajian,
  }) {
    if (namaProduk.trim().isEmpty) {
      throw const SugarLabelValidationException(
        'Nama produk kemasan wajib diisi.',
      );
    }
    if (gulaPerSajianGram < 0) {
      throw const SugarLabelValidationException(
        'Gula per sajian tidak boleh negatif.',
      );
    }
    if (jumlahSajian <= 0) {
      throw const SugarLabelValidationException(
        'Jumlah sajian per kemasan harus lebih dari 0.',
      );
    }
    if (kaloriPerSajian < 0) {
      throw const SugarLabelValidationException(
        'Kalori per sajian tidak boleh negatif.',
      );
    }
  }

  /// Klasifikasi Nutri-Grade A–D resmi BRD SehatYuk Padang v4.0:
  /// A: <= 1,0 g | B: > 1,0 – 5,0 g | C: > 5,0 – 15,0 g | D: > 15,0 g
  static String resolveGrade(double totalGulaGram) {
    if (totalGulaGram <= 1.0) return 'A';
    if (totalGulaGram <= 5.0) return 'B';
    if (totalGulaGram <= 15.0) return 'C';
    return 'D';
  }

  Future<SugarLabelResult> checkLabel({
    required String namaProduk,
    required double gulaPerSajianGram,
    required double jumlahSajian,
    required int kaloriPerSajian,
    int batasGulaUserGram = 25,
  }) async {
    validate(
      namaProduk: namaProduk,
      gulaPerSajianGram: gulaPerSajianGram,
      jumlahSajian: jumlahSajian,
      kaloriPerSajian: kaloriPerSajian,
    );

    try {
      final Map<String, dynamic> response = await _apiClient.post(
        '/sugar-label/check',
        body: <String, Object?>{
          'nama_produk': namaProduk.trim(),
          'gula_per_sajian_gram': gulaPerSajianGram,
          'jumlah_sajian': jumlahSajian,
          'kalori_per_sajian': kaloriPerSajian,
        },
      );
      final Object? data = response['data'];
      if (data is Map<String, dynamic>) {
        return SugarLabelResult.fromJson(data, isLocalCalculation: false);
      }
    } on ApiException catch (error) {
      if (error.statusCode != 404 && error.statusCode != null) {
        rethrow;
      }
    }

    return calculateLocally(
      namaProduk: namaProduk.trim(),
      gulaPerSajianGram: gulaPerSajianGram,
      jumlahSajian: jumlahSajian,
      kaloriPerSajian: kaloriPerSajian,
      batasGulaUserGram: batasGulaUserGram,
    );
  }

  static SugarLabelResult calculateLocally({
    required String namaProduk,
    required double gulaPerSajianGram,
    required double jumlahSajian,
    required int kaloriPerSajian,
    int batasGulaUserGram = 25,
  }) {
    final double totalGula = double.parse(
      (gulaPerSajianGram * jumlahSajian).toStringAsFixed(1),
    );
    final double totalSdt = double.parse((totalGula / 4.0).toStringAsFixed(1));
    final int totalKalori = (kaloriPerSajian * jumlahSajian).round();
    final String grade = resolveGrade(totalGula);
    final String level = NutritionCalculator.resolveSugarLevel(totalGula);

    final double pctUser = batasGulaUserGram > 0
        ? double.parse(((totalGula / batasGulaUserGram) * 100).toStringAsFixed(1))
        : 0.0;
    final double pctWho =
        double.parse(((totalGula / 25.0) * 100).toStringAsFixed(1));
    final double pctKemenkes =
        double.parse(((totalGula / 50.0) * 100).toStringAsFixed(1));

    final String? peringatan = jumlahSajian > 1
        ? 'Waspada jebakan sajian: 1 kemasan berisi ${jumlahSajian % 1 == 0 ? jumlahSajian.toInt() : jumlahSajian} sajian, total gulanya ${jumlahSajian % 1 == 0 ? jumlahSajian.toInt() : jumlahSajian}x lipat dari angka label!'
        : null;

    final String rekomendasi = switch (grade) {
      'A' => 'Sangat rendah gula. Pilihan aman untuk dinikmati harian.',
      'B' => 'Kadar gula tergolong terkendali. Tetap perhatikan total gula harianmu.',
      'C' =>
        'Kadar gula sedang–cukup tinggi. Imbangi dengan air putih dan kurangi minuman manis lain hari ini.',
      _ =>
        'Mendekati atau melewati batas optimal WHO (25 g/hari). Pertimbangkan berbagi kemasan atau ganti air putih / teh tawar.',
    };

    return SugarLabelResult(
      namaProduk: namaProduk,
      totalGulaGram: totalGula,
      totalGulaSdt: totalSdt,
      totalKaloriKkal: totalKalori,
      sugarGrade: grade,
      levelGula: level,
      persenBatasHarianUser: pctUser,
      persenBatasWho25g: pctWho,
      persenBatasKemenkes50g: pctKemenkes,
      peringatanSajian: peringatan,
      rekomendasiEdukatif: rekomendasi,
      sumberReferensi:
          'Permenkes RI No. 30/2013 (G4-G1-L5) & WHO Sugars Intake Guideline (2015)',
      isLocalCalculation: true,
    );
  }
}
