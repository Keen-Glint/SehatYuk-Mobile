class ExerciseEquivalent {
  const ExerciseEquivalent({
    required this.jalanCepatMenit,
    required this.joggingMenit,
    required this.konteksLokal,
  });

  final int jalanCepatMenit;
  final int joggingMenit;
  final String konteksLokal;

  factory ExerciseEquivalent.fromJson(Map<String, dynamic> json) {
    return ExerciseEquivalent(
      jalanCepatMenit: _asInt(json['jalan_cepat_menit']),
      joggingMenit: _asInt(json['jogging_menit']),
      konteksLokal: (json['konteks_lokal'] as String?)?.trim() ?? '',
    );
  }
}

class HealthyAlternative {
  const HealthyAlternative({
    required this.menuId,
    required this.namaMenu,
    required this.kaloriKkal,
    required this.gulaGram,
    required this.gulaSdt,
    required this.hematKalori,
    required this.hematGulaGram,
    required this.hematGulaSdt,
    required this.tipsPesan,
  });

  final int? menuId;
  final String namaMenu;
  final int kaloriKkal;
  final double gulaGram;
  final double gulaSdt;
  final int hematKalori;
  final double hematGulaGram;
  final double hematGulaSdt;
  final String tipsPesan;

  factory HealthyAlternative.fromJson(Map<String, dynamic> json) {
    return HealthyAlternative(
      menuId: _asNullableInt(json['menu_id']),
      namaMenu: (json['nama_menu'] as String?)?.trim() ?? '',
      kaloriKkal: _asInt(json['kalori_kkal']),
      gulaGram: _asDouble(json['gula_gram']),
      gulaSdt: _asDouble(json['gula_sdt']),
      hematKalori: _asInt(json['hemat_kalori']),
      hematGulaGram: _asDouble(json['hemat_gula_gram']),
      hematGulaSdt: _asDouble(json['hemat_gula_sdt']),
      tipsPesan: (json['tips_pesan'] as String?)?.trim() ?? '',
    );
  }
}

class PadangSwapItem {
  const PadangSwapItem({
    required this.id,
    required this.namaKuliner,
    required this.kategori,
    required this.kaloriKkal,
    required this.gulaGram,
    required this.gulaSdt,
    required this.sugarGrade,
    required this.sumberGizi,
    required this.setaraOlahraga,
    required this.alternatifSehat,
  });

  final int id;
  final String namaKuliner;
  final String kategori; // 'makanan' | 'minuman'
  final int kaloriKkal;
  final double gulaGram;
  final double gulaSdt;
  final String sugarGrade; // 'A' | 'B' | 'C' | 'D'
  final String sumberGizi;
  final ExerciseEquivalent setaraOlahraga;
  final HealthyAlternative alternatifSehat;

  factory PadangSwapItem.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> exerciseJson =
        json['setara_olahraga'] is Map<String, dynamic>
            ? json['setara_olahraga'] as Map<String, dynamic>
            : const <String, dynamic>{};

    final Map<String, dynamic> altJson =
        json['alternatif_sehat'] is Map<String, dynamic>
            ? json['alternatif_sehat'] as Map<String, dynamic>
            : const <String, dynamic>{};

    return PadangSwapItem(
      id: _asInt(json['id']),
      namaKuliner: (json['nama_kuliner'] as String?)?.trim() ?? '',
      kategori: (json['kategori'] as String?)?.trim() ?? 'makanan',
      kaloriKkal: _asInt(json['kalori_kkal']),
      gulaGram: _asDouble(json['gula_gram']),
      gulaSdt: _asDouble(json['gula_sdt']),
      sugarGrade: (json['sugar_grade'] as String?)?.trim() ?? 'C',
      sumberGizi: (json['sumber_gizi'] as String?)?.trim() ??
          'TKPI Kemenkes RI & Estimasi Sajian Lokal Padang',
      setaraOlahraga: ExerciseEquivalent.fromJson(exerciseJson),
      alternatifSehat: HealthyAlternative.fromJson(altJson),
    );
  }
}

class PadangSwapResponse {
  const PadangSwapResponse({
    required this.items,
    required this.isLocalReference,
  });

  final List<PadangSwapItem> items;
  final bool isLocalReference;
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

int? _asNullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double _asDouble(Object? value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}
