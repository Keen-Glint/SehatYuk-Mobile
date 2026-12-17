class MealPlanTarget {
  const MealPlanTarget({
    required this.kaloriHarian,
    required this.batasGulaGram,
    required this.budgetHarian,
  });

  final int kaloriHarian;
  final int batasGulaGram;
  final int budgetHarian;

  factory MealPlanTarget.fromJson(Map<String, dynamic> json) {
    return MealPlanTarget(
      kaloriHarian: _toInt(json['kalori_harian'], fallback: 1800),
      batasGulaGram: _toInt(json['batas_gula_gram'], fallback: 25),
      budgetHarian: _toInt(json['budget_harian'], fallback: 40000),
    );
  }
}

class MealPlanSlotItem {
  const MealPlanSlotItem({
    required this.id,
    required this.namaMenu,
    required this.kaloriKkal,
    required this.gulaGram,
    required this.proteinGram,
    required this.estimasiHarga,
    this.kategoriPenyajian,
    this.sugarGrade,
    this.sumberGizi,
  });

  final int id;
  final String namaMenu;
  final int kaloriKkal;
  final double gulaGram;
  final double proteinGram;
  final int estimasiHarga;
  final String? kategoriPenyajian; // 'masak' | 'beli_sehat'
  final String? sugarGrade; // 'A' | 'B' | 'C' | 'D'
  final String? sumberGizi;

  factory MealPlanSlotItem.fromJson(Map<String, dynamic> json) {
    return MealPlanSlotItem(
      id: _toInt(json['id']),
      namaMenu: (json['nama_menu'] as String?)?.trim() ?? 'Menu Sehat',
      kaloriKkal: _toInt(json['kalori_kkal']),
      gulaGram: _toDouble(json['gula_gram']),
      proteinGram: _toDouble(json['protein_gram']),
      estimasiHarga: _toInt(json['estimasi_harga']),
      kategoriPenyajian: (json['kategori_penyajian'] as String?)?.trim(),
      sugarGrade: (json['sugar_grade'] as String?)?.trim().toUpperCase(),
      sumberGizi: (json['sumber_gizi'] as String?)?.trim(),
    );
  }
}

class MealPlanSummary {
  const MealPlanSummary({
    required this.totalKalori,
    required this.totalGulaGram,
    required this.totalGulaSdt,
    required this.totalProteinGram,
    required this.totalEstimasiHarga,
    required this.statusGula,
  });

  final int totalKalori;
  final double totalGulaGram;
  final double totalGulaSdt;
  final double totalProteinGram;
  final int totalEstimasiHarga;
  final String statusGula; // 'aman' | 'waspada' | 'melewati_batas'

  factory MealPlanSummary.fromJson(Map<String, dynamic> json) {
    final double totalGula = _toDouble(json['total_gula_gram']);
    final double totalSdt = json['total_gula_sdt'] != null
        ? _toDouble(json['total_gula_sdt'])
        : double.parse((totalGula / 4.0).toStringAsFixed(1));
    return MealPlanSummary(
      totalKalori: _toInt(json['total_kalori']),
      totalGulaGram: totalGula,
      totalGulaSdt: totalSdt,
      totalProteinGram: _toDouble(json['total_protein_gram']),
      totalEstimasiHarga: _toInt(json['total_estimasi_harga']),
      statusGula: (json['status_gula'] as String?)?.trim() ?? 'aman',
    );
  }

  static MealPlanSummary compute({
    required Map<String, MealPlanSlotItem?> plan,
    required int batasGulaGram,
  }) {
    int totalKalori = 0;
    double totalGula = 0.0;
    double totalProtein = 0.0;
    int totalHarga = 0;

    for (final MealPlanSlotItem? item in plan.values) {
      if (item == null) continue;
      totalKalori += item.kaloriKkal;
      totalGula += item.gulaGram;
      totalProtein += item.proteinGram;
      totalHarga += item.estimasiHarga;
    }

    final double roundedGula = double.parse(totalGula.toStringAsFixed(1));
    final double roundedSdt = double.parse((roundedGula / 4.0).toStringAsFixed(1));
    final double roundedProtein = double.parse(totalProtein.toStringAsFixed(1));

    final String status;
    if (batasGulaGram > 0 && roundedGula > batasGulaGram) {
      status = 'melewati_batas';
    } else if (batasGulaGram > 0 && roundedGula >= batasGulaGram * 0.8) {
      status = 'waspada';
    } else {
      status = 'aman';
    }

    return MealPlanSummary(
      totalKalori: totalKalori,
      totalGulaGram: roundedGula,
      totalGulaSdt: roundedSdt,
      totalProteinGram: roundedProtein,
      totalEstimasiHarga: totalHarga,
      statusGula: status,
    );
  }
}

class MealPlanResult {
  const MealPlanResult({
    required this.target,
    required this.plan,
    required this.summary,
    this.isDemoPreview = false,
  });

  final MealPlanTarget target;
  final Map<String, MealPlanSlotItem?> plan;
  final MealPlanSummary summary;
  final bool isDemoPreview;

  static const List<String> slotOrder = <String>[
    'pagi',
    'siang',
    'malam',
    'minuman_camilan',
  ];

  bool get isEmpty =>
      plan.values.every((MealPlanSlotItem? item) => item == null);

  MealPlanResult mergeSlot({
    required String slot,
    required MealPlanSlotItem? newItem,
    MealPlanSummary? serverSummary,
  }) {
    final Map<String, MealPlanSlotItem?> updated =
        Map<String, MealPlanSlotItem?>.from(plan);
    updated[slot] = newItem;
    return MealPlanResult(
      target: target,
      plan: updated,
      summary: serverSummary ??
          MealPlanSummary.compute(
            plan: updated,
            batasGulaGram: target.batasGulaGram,
          ),
      isDemoPreview: isDemoPreview,
    );
  }

  factory MealPlanResult.fromJson(
    Map<String, dynamic> json, {
    bool isDemoPreview = false,
  }) {
    final MealPlanTarget target = json['target'] is Map<String, dynamic>
        ? MealPlanTarget.fromJson(json['target'] as Map<String, dynamic>)
        : const MealPlanTarget(
            kaloriHarian: 1800,
            batasGulaGram: 25,
            budgetHarian: 40000,
          );

    final Map<String, MealPlanSlotItem?> parsedPlan =
        <String, MealPlanSlotItem?>{};
    final Object? rawPlan = json['plan'];
    if (rawPlan is Map<String, dynamic>) {
      for (final String slot in slotOrder) {
        final Object? slotObj = rawPlan[slot];
        if (slotObj is Map<String, dynamic>) {
          parsedPlan[slot] = MealPlanSlotItem.fromJson(slotObj);
        } else {
          parsedPlan[slot] = null;
        }
      }
    }

    final MealPlanSummary summary = json['summary'] is Map<String, dynamic>
        ? MealPlanSummary.fromJson(json['summary'] as Map<String, dynamic>)
        : MealPlanSummary.compute(
            plan: parsedPlan,
            batasGulaGram: target.batasGulaGram,
          );

    return MealPlanResult(
      target: target,
      plan: parsedPlan,
      summary: summary,
      isDemoPreview: isDemoPreview,
    );
  }
}

int _toInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) {
    return int.tryParse(value) ?? double.tryParse(value)?.round() ?? fallback;
  }
  return fallback;
}

double _toDouble(Object? value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}
