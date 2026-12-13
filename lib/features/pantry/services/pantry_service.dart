import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/recommendation_result.dart';

class SavedPantryState {
  const SavedPantryState({
    required this.alatMasak,
    required this.bahanTersedia,
    required this.sisaAnggaran,
  });

  final List<String> alatMasak;
  final List<String> bahanTersedia;
  final int sisaAnggaran;
}

class PantryService {
  const PantryService(this._apiClient);

  static const String _toolsKey = 'sehatyuk_pantry_tools_v1';
  static const String _ingredientsKey = 'sehatyuk_pantry_ingredients_v1';
  static const String _budgetKey = 'sehatyuk_pantry_budget_v1';

  final ApiClient _apiClient;

  Future<SavedPantryState> loadLocalSelection() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> tools =
        prefs.getStringList(_toolsKey) ?? <String>['rice_cooker'];
    final List<String> ingredients =
        prefs.getStringList(_ingredientsKey) ?? <String>['beras', 'telur'];
    final int budget = prefs.getInt(_budgetKey) ?? 25000;

    return SavedPantryState(
      alatMasak: tools,
      bahanTersedia: ingredients,
      sisaAnggaran: budget,
    );
  }

  Future<void> saveLocalSelection({
    required List<String> alatMasak,
    required List<String> bahanTersedia,
    required int sisaAnggaran,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_toolsKey, alatMasak);
    await prefs.setStringList(_ingredientsKey, bahanTersedia);
    await prefs.setInt(_budgetKey, sisaAnggaran);
  }

  Future<RecommendationResult> previewRecommendations({
    required List<String> alatMasak,
    required List<String> bahanTersedia,
    required int sisaAnggaran,
  }) async {
    final Map<String, dynamic> response = await _apiClient.post(
      '/recommendations/preview',
      body: <String, Object?>{
        'alat_masak': alatMasak,
        'bahan_tersedia': bahanTersedia,
        'sisa_anggaran': sisaAnggaran,
      },
    );

    final Object? data = response['data'];
    if (data is Map<String, dynamic>) {
      return RecommendationResult.fromJson(data);
    }

    throw const ApiException(
      message: 'Format rekomendasi 3-Tier tidak sesuai dari server.',
    );
  }
}
