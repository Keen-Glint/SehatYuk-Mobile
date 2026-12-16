import '../../../core/utils/nutrition_utils.dart';

class MenuItem {
  const MenuItem({
    required this.id,
    required this.namaMenu,
    required this.kategori,
    required this.estimasiHarga,
    required this.alatMasak,
    required this.bahanUtama,
    required this.deskripsi,
    this.tier,
    this.bahanKurang = const <String>[],
    this.tag,
    this.caraBuat,
    this.jenis = 'makanan',
    this.cocokDiet = const <String>[],
    this.kaloriKkal,
    this.gulaGram,
    this.proteinGram,
    this.seratGram,
    this.levelGula,
    this.sugarGrade,
    this.sumberGizi,
    this.isPadangLocal = false,
  });

  final int id;
  final String namaMenu;
  final String kategori; // 'masak' | 'warteg' | 'beli_sehat'
  final int estimasiHarga;
  final List<String> alatMasak;
  final List<String> bahanUtama;
  final String deskripsi;
  final String? tier; // 'tier_1' | 'tier_2' | 'tier_3'
  final List<String> bahanKurang;
  final String? tag;
  final String? caraBuat;

  // Field gizi BRD v3.0 (opsional agar 100% kompatibel dengan API v2.2)
  final String jenis; // 'makanan' | 'minuman'
  final List<String> cocokDiet;
  final int? kaloriKkal;
  final double? gulaGram;
  final double? proteinGram;
  final double? seratGram;
  final String? levelGula; // 'rendah' | 'sedang' | 'tinggi'
  final String? sugarGrade; // 'A' | 'B' | 'C' | 'D'
  final String? sumberGizi;
  final bool isPadangLocal;

  bool get isMasak => kategori == 'masak';
  bool get isWarteg => kategori == 'warteg' || kategori == 'beli_sehat';
  bool get hasNutritionData =>
      kaloriKkal != null || gulaGram != null || proteinGram != null;

  String? get resolvedSugarLevel {
    if (levelGula != null && levelGula!.isNotEmpty) {
      return levelGula;
    }
    if (gulaGram != null) {
      return NutritionCalculator.resolveSugarLevel(gulaGram!);
    }
    return null;
  }

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    final String kategoriRaw =
        (json['kategori_penyajian'] as String?)?.trim() ??
            (json['kategori'] as String?)?.trim() ??
            'masak';

    return MenuItem(
      id: _toInt(json['id']),
      namaMenu: (json['nama_menu'] as String?)?.trim() ?? '',
      kategori: kategoriRaw,
      estimasiHarga: _toInt(json['estimasi_harga']),
      alatMasak: _toStringList(json['alat_masak']),
      bahanUtama: _toStringList(json['bahan_utama']),
      bahanKurang: _toStringList(json['bahan_kurang']),
      tier: (json['tier'] as String?)?.trim(),
      tag: (json['tag'] as String?)?.trim(),
      deskripsi: (json['deskripsi'] as String?)?.trim() ?? '',
      caraBuat: (json['cara_buat'] as String?)?.trim(),
      jenis: (json['jenis'] as String?)?.trim() ?? 'makanan',
      cocokDiet: _toStringList(json['cocok_diet']),
      kaloriKkal: _toNullableInt(json['kalori_kkal']),
      gulaGram: _toNullableDouble(json['gula_gram']),
      proteinGram: _toNullableDouble(json['protein_gram']),
      seratGram: _toNullableDouble(json['serat_gram']),
      levelGula: (json['level_gula'] as String?)?.trim(),
      sugarGrade: (json['sugar_grade'] as String?)?.trim(),
      sumberGizi: (json['sumber_gizi'] as String?)?.trim(),
      isPadangLocal: _toBool(json['is_padang_local']),
    );
  }

  static bool _toBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final String normalized = value.trim().toLowerCase();
      return normalized == 'true' || normalized == '1';
    }
    return false;
  }

  static int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static int? _toNullableInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static double? _toNullableDouble(Object? value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static List<String> _toStringList(Object? value) {
    if (value is List<dynamic>) {
      return value.whereType<String>().toList(growable: false);
    }
    return const <String>[];
  }
}
