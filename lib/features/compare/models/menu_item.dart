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
  });

  final int id;
  final String namaMenu;
  final String kategori; // 'masak' | 'warteg'
  final int estimasiHarga;
  final List<String> alatMasak;
  final List<String> bahanUtama;
  final String deskripsi;
  final String? tier; // 'tier_1' | 'tier_2' | 'tier_3'
  final List<String> bahanKurang;
  final String? tag;
  final String? caraBuat;

  bool get isMasak => kategori == 'masak';
  bool get isWarteg => kategori == 'warteg';

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    return MenuItem(
      id: _toInt(json['id']),
      namaMenu: (json['nama_menu'] as String?)?.trim() ?? '',
      kategori: (json['kategori'] as String?)?.trim() ?? 'masak',
      estimasiHarga: _toInt(json['estimasi_harga']),
      alatMasak: _toStringList(json['alat_masak']),
      bahanUtama: _toStringList(json['bahan_utama']),
      bahanKurang: _toStringList(json['bahan_kurang']),
      tier: (json['tier'] as String?)?.trim(),
      tag: (json['tag'] as String?)?.trim(),
      deskripsi: (json['deskripsi'] as String?)?.trim() ?? '',
      caraBuat: (json['cara_buat'] as String?)?.trim(),
    );
  }

  static int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static List<String> _toStringList(Object? value) {
    if (value is List<dynamic>) {
      return value.whereType<String>().toList(growable: false);
    }
    return const <String>[];
  }
}
