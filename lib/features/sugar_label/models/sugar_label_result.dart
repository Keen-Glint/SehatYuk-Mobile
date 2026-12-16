class SugarLabelResult {
  const SugarLabelResult({
    required this.namaProduk,
    required this.totalGulaGram,
    required this.totalGulaSdt,
    required this.totalKaloriKkal,
    required this.sugarGrade,
    required this.levelGula,
    required this.persenBatasHarianUser,
    required this.persenBatasWho25g,
    required this.persenBatasKemenkes50g,
    required this.rekomendasiEdukatif,
    required this.sumberReferensi,
    this.peringatanSajian,
    this.isLocalCalculation = false,
  });

  final String namaProduk;
  final double totalGulaGram;
  final double totalGulaSdt;
  final int totalKaloriKkal;
  final String sugarGrade; // 'A' | 'B' | 'C' | 'D'
  final String levelGula; // 'rendah' | 'sedang' | 'tinggi'
  final double persenBatasHarianUser;
  final double persenBatasWho25g;
  final double persenBatasKemenkes50g;
  final String? peringatanSajian;
  final String rekomendasiEdukatif;
  final String sumberReferensi;
  final bool isLocalCalculation;

  factory SugarLabelResult.fromJson(
    Map<String, dynamic> json, {
    bool isLocalCalculation = false,
  }) {
    return SugarLabelResult(
      namaProduk: (json['nama_produk'] as String?)?.trim() ?? '',
      totalGulaGram: _asDouble(json['total_gula_gram']),
      totalGulaSdt: _asDouble(json['total_gula_sdt']),
      totalKaloriKkal: _asInt(json['total_kalori_kkal']),
      sugarGrade: (json['sugar_grade'] as String?)?.trim() ?? 'C',
      levelGula: (json['level_gula'] as String?)?.trim() ?? 'sedang',
      persenBatasHarianUser: _asDouble(json['persen_batas_harian_user']),
      persenBatasWho25g: _asDouble(json['persen_batas_who_25g']),
      persenBatasKemenkes50g: _asDouble(json['persen_batas_kemenkes_50g']),
      peringatanSajian: (json['peringatan_sajian'] as String?)?.trim(),
      rekomendasiEdukatif:
          (json['rekomendasi_edukatif'] as String?)?.trim() ?? '',
      sumberReferensi: (json['sumber_referensi'] as String?)?.trim() ??
          'Permenkes RI No. 30/2013 (G4-G1-L5) & WHO Sugars Intake Guideline (2015)',
      isLocalCalculation: isLocalCalculation,
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _asDouble(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
