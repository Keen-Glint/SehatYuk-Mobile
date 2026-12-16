class VisionDetectedItem {
  const VisionDetectedItem({
    required this.nama,
    required this.estimasiPorsi,
    required this.kaloriKkal,
    required this.gulaGram,
    required this.proteinGram,
    required this.seratGram,
    required this.sumberGizi,
  });

  final String nama;
  final String estimasiPorsi;
  final int kaloriKkal;
  final double gulaGram;
  final double proteinGram;
  final double seratGram;
  final String sumberGizi;

  factory VisionDetectedItem.fromJson(Map<String, dynamic> json) {
    return VisionDetectedItem(
      nama: (json['nama'] as String?)?.trim() ?? 'Item Makanan',
      estimasiPorsi: (json['estimasi_porsi'] as String?)?.trim() ?? '1 porsi',
      kaloriKkal: _toInt(json['kalori_kkal']),
      gulaGram: _toDouble(json['gula_gram']),
      proteinGram: _toDouble(json['protein_gram']),
      seratGram: _toDouble(json['serat_gram']),
      sumberGizi: (json['sumber_gizi'] as String?)?.trim() ??
          'TKPI Kemenkes RI',
    );
  }
}

class VisionTotals {
  const VisionTotals({
    required this.kaloriKkal,
    required this.gulaGram,
    required this.gulaSdt,
    required this.proteinGram,
    required this.seratGram,
    required this.levelGula,
    required this.sugarGrade,
  });

  final int kaloriKkal;
  final double gulaGram;
  final double gulaSdt;
  final double proteinGram;
  final double seratGram;
  final String levelGula; // 'rendah' | 'sedang' | 'tinggi'
  final String sugarGrade; // 'A' | 'B' | 'C' | 'D'

  factory VisionTotals.fromJson(Map<String, dynamic> json) {
    final double gula = _toDouble(json['gula_gram']);
    final double sdt = json['gula_sdt'] != null
        ? _toDouble(json['gula_sdt'])
        : double.parse((gula / 4.0).toStringAsFixed(1));
    return VisionTotals(
      kaloriKkal: _toInt(json['kalori_kkal']),
      gulaGram: gula,
      gulaSdt: sdt,
      proteinGram: _toDouble(json['protein_gram']),
      seratGram: _toDouble(json['serat_gram']),
      levelGula: (json['level_gula'] as String?)?.trim() ?? 'rendah',
      sugarGrade: (json['sugar_grade'] as String?)?.trim().toUpperCase() ?? 'B',
    );
  }
}

class VisionDietFit {
  const VisionDietFit({
    required this.status,
    required this.label,
    required this.alasan,
    required this.saranPenyesuaian,
    this.sisaKaloriSetelah,
    this.sisaGulaSetelah,
  });

  /// 'cocok' | 'perlu_penyesuaian' | 'melebihi_batas'
  final String status;
  final String label;
  final String alasan;
  final String saranPenyesuaian;
  final int? sisaKaloriSetelah;
  final double? sisaGulaSetelah;

  factory VisionDietFit.fromJson(Map<String, dynamic> json) {
    final String statusRaw =
        (json['status'] as String?)?.trim() ?? 'perlu_penyesuaian';
    final String defaultLabel = switch (statusRaw) {
      'cocok' => 'Cocok dengan Target',
      'melebihi_batas' => 'Melebihi Batas Hari Ini',
      _ => 'Boleh dengan Penyesuaian',
    };

    return VisionDietFit(
      status: statusRaw,
      label: (json['label'] as String?)?.trim().isNotEmpty == true
          ? (json['label'] as String).trim()
          : defaultLabel,
      alasan: (json['alasan'] as String?)?.trim() ?? '',
      saranPenyesuaian: (json['saran_penyesuaian'] as String?)?.trim() ?? '',
      sisaKaloriSetelah: _toNullableInt(json['sisa_kalori_setelah']),
      sisaGulaSetelah: _toNullableDouble(json['sisa_gula_setelah']),
    );
  }
}

class VisionIsiPiringku {
  const VisionIsiPiringku({
    required this.karbohidratOk,
    required this.proteinOk,
    required this.sayurOk,
    required this.buahOk,
    required this.catatan,
  });

  final bool karbohidratOk;
  final bool proteinOk;
  final bool sayurOk;
  final bool buahOk;
  final String catatan;

  factory VisionIsiPiringku.fromJson(Map<String, dynamic> json) {
    return VisionIsiPiringku(
      karbohidratOk: _toBool(json['karbohidrat_ok']),
      proteinOk: _toBool(json['protein_ok']),
      sayurOk: _toBool(json['sayur_ok']),
      buahOk: _toBool(json['buah_ok']),
      catatan: (json['catatan'] as String?)?.trim() ?? '',
    );
  }
}

class VisionAnalysisResult {
  const VisionAnalysisResult({
    required this.mode,
    required this.detectedItems,
    required this.totals,
    required this.dietFit,
    this.isiPiringku,
    required this.disclaimer,
    this.isDemoPreview = false,
  });

  final String mode; // 'plate' | 'nutrition_label'
  final List<VisionDetectedItem> detectedItems;
  final VisionTotals totals;
  final VisionDietFit dietFit;
  final VisionIsiPiringku? isiPiringku;
  final String disclaimer;
  final bool isDemoPreview;

  String buildSummaryMealName() {
    if (detectedItems.isEmpty) {
      return mode == 'nutrition_label'
          ? 'Produk Kemasan (Scan Label)'
          : 'Menu Piring (Snap Gizi)';
    }
    final List<String> names = detectedItems
        .map((VisionDetectedItem item) => item.nama)
        .where((String name) => name.isNotEmpty)
        .take(3)
        .toList(growable: false);
    if (names.isEmpty) {
      return 'Menu Piring (Snap Gizi)';
    }
    return names.join(' + ');
  }

  factory VisionAnalysisResult.fromJson(
    Map<String, dynamic> json, {
    bool isDemoPreview = false,
  }) {
    final Object? rawItems = json['detected_items'];
    final List<VisionDetectedItem> items = rawItems is List<dynamic>
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(VisionDetectedItem.fromJson)
            .toList(growable: false)
        : const <VisionDetectedItem>[];

    final Map<String, dynamic> totalsMap = json['totals'] is Map<String, dynamic>
        ? json['totals'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final Map<String, dynamic> dietFitMap =
        json['diet_fit'] is Map<String, dynamic>
            ? json['diet_fit'] as Map<String, dynamic>
            : const <String, dynamic>{};

    final VisionIsiPiringku? isiPiringku =
        json['isi_piringku'] is Map<String, dynamic>
            ? VisionIsiPiringku.fromJson(
                json['isi_piringku'] as Map<String, dynamic>,
              )
            : null;

    return VisionAnalysisResult(
      mode: (json['mode'] as String?)?.trim() ?? 'plate',
      detectedItems: items,
      totals: VisionTotals.fromJson(totalsMap),
      dietFit: VisionDietFit.fromJson(dietFitMap),
      isiPiringku: isiPiringku,
      disclaimer: (json['disclaimer'] as String?)?.trim().isNotEmpty == true
          ? (json['disclaimer'] as String).trim()
          : 'Estimasi visual berbasis referensi TKPI Kemenkes RI (non-diagnostik). Sesuaikan porsi sebelum mencatat.',
      isDemoPreview: isDemoPreview,
    );
  }
}

int _toInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? double.tryParse(value)?.round() ?? 0;
  return 0;
}

int? _toNullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? double.tryParse(value)?.round();
  return null;
}

double _toDouble(Object? value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

double? _toNullableDouble(Object? value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

bool _toBool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final String normalized = value.trim().toLowerCase();
    return normalized == 'true' || normalized == '1';
  }
  return false;
}
