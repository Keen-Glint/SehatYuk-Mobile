import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/padang_swap_item.dart';

class PadangSwapService {
  const PadangSwapService(this._apiClient);

  final ApiClient _apiClient;

  /// Mengambil daftar Tukar Menu Padang dari `GET /api/v1/padang/swap-menus`.
  /// Jika endpoint v4.0 belum terpasang di server (404 / offline), menggunakan
  /// referensi kurasi TKPI lokal Kota Padang agar tetap bisa diuji & didemokan.
  Future<PadangSwapResponse> fetchSwapMenus({
    String? search,
    String? kategori,
  }) async {
    final Map<String, String> query = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (kategori != null && kategori.trim().isNotEmpty) {
      query['kategori'] = kategori.trim();
    }

    try {
      final Map<String, dynamic> response = await _apiClient.get(
        '/padang/swap-menus',
        queryParameters: query,
      );
      final Object? data = response['data'];
      if (data is List<dynamic>) {
        final List<PadangSwapItem> items = data
            .whereType<Map<String, dynamic>>()
            .map(PadangSwapItem.fromJson)
            .toList(growable: false);
        return PadangSwapResponse(items: items, isLocalReference: false);
      }
    } on ApiException catch (error) {
      if (error.statusCode != 404 && error.statusCode != null) {
        rethrow;
      }
    }

    final String keyword = (search ?? '').trim().toLowerCase();
    final List<PadangSwapItem> filtered = _fallbackPadangItems.where((
      PadangSwapItem item,
    ) {
      if (kategori != null &&
          kategori.isNotEmpty &&
          item.kategori != kategori) {
        return false;
      }
      if (keyword.isNotEmpty) {
        final String haystack =
            '${item.namaKuliner} ${item.alternatifSehat.namaMenu}'.toLowerCase();
        return haystack.contains(keyword);
      }
      return true;
    }).toList(growable: false);

    return PadangSwapResponse(items: filtered, isLocalReference: true);
  }

  static const List<PadangSwapItem> _fallbackPadangItems = <PadangSwapItem>[
    PadangSwapItem(
      id: 1,
      namaKuliner: 'Teh Talua Manis (1 Gelas)',
      kategori: 'minuman',
      kaloriKkal: 265,
      gulaGram: 26.0,
      gulaSdt: 6.5,
      sugarGrade: 'D',
      sumberGizi: 'TKPI Kemenkes RI & Estimasi Sajian Lokal Padang',
      setaraOlahraga: ExerciseEquivalent(
        jalanCepatMenit: 53,
        joggingMenit: 28,
        konteksLokal:
            'Setara jogging ~28 menit keliling GOR H. Agus Salim atau jalan cepat 53 menit di Pantai Padang.',
      ),
      alternatifSehat: HealthyAlternative(
        menuId: null,
        namaMenu: 'Kopi Kawa Daun / Teh Hijau Tawar',
        kaloriKkal: 10,
        gulaGram: 0.0,
        gulaSdt: 0.0,
        hematKalori: 255,
        hematGulaGram: 26.0,
        hematGulaSdt: 6.5,
        tipsPesan:
            'Pesan tawar tanpa kental manis agar batas gula harian tetap aman.',
      ),
    ),
    PadangSwapItem(
      id: 2,
      namaKuliner: 'Nasi Rendang + Kuah Gulai Ampera',
      kategori: 'makanan',
      kaloriKkal: 740,
      gulaGram: 5.0,
      gulaSdt: 1.3,
      sugarGrade: 'B',
      sumberGizi: 'TKPI Kemenkes RI & Estimasi Sajian Ampera Padang',
      setaraOlahraga: ExerciseEquivalent(
        jalanCepatMenit: 110,
        joggingMenit: 65,
        konteksLokal:
            'Setara jogging ~65 menit keliling GOR H. Agus Salim atau jalan cepat dari Pantai Padang ke Muaro.',
      ),
      alternatifSehat: HealthyAlternative(
        menuId: null,
        namaMenu: 'Nasi ½ Porsi + Ikan Asam Padeh + Daun Singkong',
        kaloriKkal: 410,
        gulaGram: 2.0,
        gulaSdt: 0.5,
        hematKalori: 330,
        hematGulaGram: 3.0,
        hematGulaSdt: 0.8,
        tipsPesan:
            'Di Ampera, minta nasi separuh, hindari siraman kuah gulai, dan perbanyak sayur daun singkong.',
      ),
    ),
    PadangSwapItem(
      id: 3,
      namaKuliner: 'Es Tebak / Es Cendol Manis',
      kategori: 'minuman',
      kaloriKkal: 310,
      gulaGram: 32.0,
      gulaSdt: 8.0,
      sugarGrade: 'D',
      sumberGizi: 'TKPI Kemenkes RI & Estimasi Sajian Lokal Padang',
      setaraOlahraga: ExerciseEquivalent(
        jalanCepatMenit: 62,
        joggingMenit: 33,
        konteksLokal:
            'Setara jogging ~33 menit di GOR H. Agus Salim atau jalan cepat 62 menit menyusuri Pantai Padang.',
      ),
      alternatifSehat: HealthyAlternative(
        menuId: null,
        namaMenu: 'Air Kelapa Muda Murni (Tanpa Sirup)',
        kaloriKkal: 55,
        gulaGram: 6.0,
        gulaSdt: 1.5,
        hematKalori: 255,
        hematGulaGram: 26.0,
        hematGulaSdt: 6.5,
        tipsPesan:
            'Pesan kelapa muda murni tanpa tambahan sirup/gula cair saat bersantai di Pantai Padang.',
      ),
    ),
    PadangSwapItem(
      id: 4,
      namaKuliner: 'Ayam Gulai Santan Kental + Nasi',
      kategori: 'makanan',
      kaloriKkal: 650,
      gulaGram: 4.5,
      gulaSdt: 1.1,
      sugarGrade: 'A',
      sumberGizi: 'TKPI Kemenkes RI & Estimasi Sajian Ampera Padang',
      setaraOlahraga: ExerciseEquivalent(
        jalanCepatMenit: 95,
        joggingMenit: 55,
        konteksLokal:
            'Setara jogging ~55 menit keliling GOR H. Agus Salim.',
      ),
      alternatifSehat: HealthyAlternative(
        menuId: null,
        namaMenu: 'Ayam Pop Tanpa Kulit + Lalapan Timun',
        kaloriKkal: 380,
        gulaGram: 1.5,
        gulaSdt: 0.4,
        hematKalori: 270,
        hematGulaGram: 3.0,
        hematGulaSdt: 0.7,
        tipsPesan:
            'Pilih bagian dada ayam pop tanpa kulit dan gunakan sambal secukupnya.',
      ),
    ),
    PadangSwapItem(
      id: 5,
      namaKuliner: 'Bubur Kampiun (1 Mangkuk)',
      kategori: 'makanan',
      kaloriKkal: 420,
      gulaGram: 28.0,
      gulaSdt: 7.0,
      sugarGrade: 'D',
      sumberGizi: 'TKPI Kemenkes RI & Estimasi Sajian Lokal Padang',
      setaraOlahraga: ExerciseEquivalent(
        jalanCepatMenit: 75,
        joggingMenit: 42,
        konteksLokal:
            'Setara jalan cepat ~75 menit di Pantai Padang atau jogging 42 menit di GOR H. Agus Salim.',
      ),
      alternatifSehat: HealthyAlternative(
        menuId: null,
        namaMenu: 'Soto Padang Kuah Bening (Porsi Sedang)',
        kaloriKkal: 310,
        gulaGram: 2.5,
        gulaSdt: 0.6,
        hematKalori: 110,
        hematGulaGram: 25.5,
        hematGulaSdt: 6.4,
        tipsPesan:
            'Minta daging tanpa lemak berlebih dan kurangi kerupuk merah untuk sarapan lebih tinggi protein.',
      ),
    ),
  ];
}
