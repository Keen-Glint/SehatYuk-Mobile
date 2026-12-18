import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/menu_item.dart';

class MenuService {
  const MenuService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<MenuItem>> fetchMenus({
    String? search,
    String? kategori,
    String? alatMasak,
    String? bahanUtama,
    int? maxHarga,
  }) async {
    final Map<String, String> query = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (kategori != null && kategori.trim().isNotEmpty) {
      final String normalized = kategori.trim() == 'warteg'
          ? 'beli_sehat'
          : kategori.trim();
      query['kategori_penyajian'] = normalized;
    }
    if (alatMasak != null && alatMasak.trim().isNotEmpty) {
      query['alat_masak'] = alatMasak.trim();
    }
    if (bahanUtama != null && bahanUtama.trim().isNotEmpty) {
      query['bahan_utama'] = bahanUtama.trim();
    }
    if (maxHarga != null) {
      query['max_harga'] = '$maxHarga';
    }

    final Map<String, dynamic> response = await _apiClient.get(
      '/menus',
      queryParameters: query,
    );

    final Object? data = response['data'];
    if (data is List<dynamic>) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(MenuItem.fromJson)
          .toList(growable: false);
    }

    throw const ApiException(
      message: 'Format katalog menu tidak sesuai dari server.',
    );
  }
}
