import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/vision_analysis.dart';

class VisionValidationException implements Exception {
  const VisionValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class VisionService {
  const VisionService(this._apiClient);

  final ApiClient _apiClient;

  static const int maxImageBytes = 5 * 1024 * 1024; // 5 MB sesuai kontrak API v4.0
  static const Set<String> allowedModes = <String>{'plate', 'nutrition_label'};
  static const Set<String> allowedExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  static void validateUpload({
    required List<int> imageBytes,
    required String filename,
    required String mode,
    String? waktuMakan,
  }) {
    if (imageBytes.isEmpty) {
      throw const VisionValidationException(
        'Foto belum dipilih atau file gambar kosong.',
      );
    }
    if (imageBytes.length > maxImageBytes) {
      throw const VisionValidationException(
        'Ukuran foto melebihi batas maksimal 5 MB. Pilih foto lain atau kecilkan resolusinya.',
      );
    }

    final String lowerName = filename.trim().toLowerCase();
    final int dotIndex = lowerName.lastIndexOf('.');
    final String ext = dotIndex >= 0 ? lowerName.substring(dotIndex + 1) : '';
    if (!allowedExtensions.contains(ext)) {
      throw const VisionValidationException(
        'Format foto harus JPG, JPEG, PNG, atau WEBP.',
      );
    }

    if (!allowedModes.contains(mode)) {
      throw VisionValidationException('Mode analisis tidak valid: $mode');
    }

    if (waktuMakan != null &&
        waktuMakan.isNotEmpty &&
        !MasterSlugs.mealTimeSlugs.contains(waktuMakan)) {
      throw VisionValidationException(
        'Slug waktu makan tidak valid: $waktuMakan',
      );
    }
  }

  Future<VisionAnalysisResult> analyzeMeal({
    required List<int> imageBytes,
    required String filename,
    String mode = 'plate',
    String? waktuMakan,
  }) async {
    validateUpload(
      imageBytes: imageBytes,
      filename: filename,
      mode: mode,
      waktuMakan: waktuMakan,
    );

    final Map<String, String> fields = <String, String>{
      'mode': mode,
      if (waktuMakan != null && waktuMakan.isNotEmpty)
        'waktu_makan': waktuMakan,
    };

    final Map<String, dynamic> response = await _apiClient.postMultipart(
      '/vision/analyze-meal',
      fileField: 'image',
      fileBytes: imageBytes,
      filename: filename,
      fields: fields,
      requiresAuth: true,
    );

    final Object? data = response['data'];
    if (data is Map<String, dynamic>) {
      return VisionAnalysisResult.fromJson(data, isDemoPreview: false);
    }

    throw const ApiException(
      message: 'Respons analisis gizi dari server tidak lengkap. Silakan coba lagi.',
    );
  }

  /// Contoh hasil demo transparan (hanya ditampilkan jika pengguna menekan
  /// tombol "Lihat Contoh Output" saat endpoint backend v4.0 belum aktif/404).
  static VisionAnalysisResult demoPreview({required String mode}) {
    if (mode == 'nutrition_label') {
      return const VisionAnalysisResult(
        mode: 'nutrition_label',
        detectedItems: <VisionDetectedItem>[
          VisionDetectedItem(
            nama: 'Minuman Teh Kemasan (2 Sajian/Botol)',
            estimasiPorsi: '1 botol utuh (500 ml)',
            kaloriKkal: 120,
            gulaGram: 24.0,
            proteinGram: 0.0,
            seratGram: 0.0,
            sumberGizi: 'Tabel Informasi Nilai Gizi & Permenkes 30/2013',
          ),
        ],
        totals: VisionTotals(
          kaloriKkal: 120,
          gulaGram: 24.0,
          gulaSdt: 6.0,
          proteinGram: 0.0,
          seratGram: 0.0,
          levelGula: 'tinggi',
          sugarGrade: 'D',
        ),
        dietFit: VisionDietFit(
          status: 'melebihi_batas',
          label: 'Mendekati / Melewati Batas Gula',
          alasan:
              'Satu botol mengandung 2 sajian (24 g gula / 6 sdt), hampir menyentuh batas optimal WHO 25 g/hari.',
          saranPenyesuaian:
              'Pertimbangkan berbagi kemasan atau pilih teh tawar / Kopi Kawa Daun tanpa gula.',
        ),
        disclaimer:
            'Mode contoh lokal (endpoint /vision/analyze-meal belum aktif di server). Estimasi non-diagnostik.',
        isDemoPreview: true,
      );
    }

    return const VisionAnalysisResult(
      mode: 'plate',
      detectedItems: <VisionDetectedItem>[
        VisionDetectedItem(
          nama: 'Nasi Putih',
          estimasiPorsi: '1,5 centong (~150 g)',
          kaloriKkal: 195,
          gulaGram: 0.2,
          proteinGram: 4.0,
          seratGram: 0.5,
          sumberGizi: 'TKPI Kemenkes RI',
        ),
        VisionDetectedItem(
          nama: 'Ayam Gulai Padang',
          estimasiPorsi: '1 potong sedang (~100 g)',
          kaloriKkal: 345,
          gulaGram: 2.8,
          proteinGram: 21.0,
          seratGram: 1.0,
          sumberGizi: 'TKPI Kemenkes RI',
        ),
        VisionDetectedItem(
          nama: 'Daun Singkong Rebus & Sambal Ijo',
          estimasiPorsi: '1 porsi kecil (~60 g)',
          kaloriKkal: 80,
          gulaGram: 1.5,
          proteinGram: 3.0,
          seratGram: 2.5,
          sumberGizi: 'TKPI Kemenkes RI',
        ),
      ],
      totals: VisionTotals(
        kaloriKkal: 620,
        gulaGram: 4.5,
        gulaSdt: 1.1,
        proteinGram: 28.0,
        seratGram: 4.0,
        levelGula: 'rendah',
        sugarGrade: 'B',
      ),
      dietFit: VisionDietFit(
        status: 'perlu_penyesuaian',
        label: 'Boleh dengan Penyesuaian',
        alasan:
            'Cukup padat kalori dari santan gulai dan menghabiskan sekitar 38% target kalori harianmu.',
        saranPenyesuaian:
            'Kurangi nasi menjadi setengah porsi dan hindari siraman kuah gulai berlebih.',
      ),
      isiPiringku: VisionIsiPiringku(
        karbohidratOk: true,
        proteinOk: true,
        sayurOk: true,
        buahOk: false,
        catatan:
            'Tambahkan 1 porsi buah segar (mis. pepaya/pisang) agar melengkapi pedoman Isi Piringku Kemenkes RI.',
      ),
      disclaimer:
          'Mode contoh lokal (endpoint /vision/analyze-meal belum aktif di server). Estimasi visual berbasis TKPI Kemenkes RI (non-diagnostik).',
      isDemoPreview: true,
    );
  }
}
