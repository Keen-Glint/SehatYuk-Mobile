import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/meal_plan.dart';

class MealPlanValidationException implements Exception {
  const MealPlanValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MealPlanService {
  const MealPlanService(this._apiClient);

  final ApiClient _apiClient;

  static void validateRequest({
    required String slot,
    required int budgetHarian,
  }) {
    if (slot != 'all' && !MasterSlugs.mealTimeSlugs.contains(slot)) {
      throw MealPlanValidationException('Slot waktu makan tidak valid: $slot');
    }
    if (budgetHarian < 0) {
      throw const MealPlanValidationException(
        'Budget harian tidak boleh negatif.',
      );
    }
  }

  Future<MealPlanResult> generate({
    String slot = 'all',
    List<int> excludeMenuIds = const <int>[],
    int budgetHarian = 40000,
    MealPlanResult? currentPlan,
  }) async {
    validateRequest(slot: slot, budgetHarian: budgetHarian);

    final Map<String, dynamic> response = await _apiClient.post(
      '/meal-plan/generate',
      body: <String, Object?>{
        'slot': slot,
        'exclude_menu_ids': excludeMenuIds,
        'budget_harian': budgetHarian,
      },
      requiresAuth: true,
    );

    final Object? data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Respons meal plan dari server tidak lengkap. Silakan coba lagi.',
      );
    }

    if (slot != 'all' && currentPlan != null) {
      final Object? rawPlan = data['plan'];
      MealPlanSlotItem? replacement;
      if (rawPlan is Map<String, dynamic> &&
          rawPlan[slot] is Map<String, dynamic>) {
        replacement = MealPlanSlotItem.fromJson(
          rawPlan[slot] as Map<String, dynamic>,
        );
      } else if (data['menu'] is Map<String, dynamic>) {
        replacement = MealPlanSlotItem.fromJson(
          data['menu'] as Map<String, dynamic>,
        );
      }
      final MealPlanSummary? summary = data['summary'] is Map<String, dynamic>
          ? MealPlanSummary.fromJson(data['summary'] as Map<String, dynamic>)
          : null;
      return currentPlan.mergeSlot(
        slot: slot,
        newItem: replacement,
        serverSummary: summary,
      );
    }

    return MealPlanResult.fromJson(data, isDemoPreview: false);
  }

  /// Katalog contoh lokal kurasi TKPI & kuliner Padang (hanya dipakai jika
  /// pengguna menekan tombol "Lihat Contoh Rencana Lokal" saat endpoint
  /// backend v4.0 belum aktif / 404).
  static const Map<String, List<MealPlanSlotItem>> _demoPool =
      <String, List<MealPlanSlotItem>>{
    'pagi': <MealPlanSlotItem>[
      MealPlanSlotItem(
        id: 1001,
        namaMenu: 'Oatmeal Telur Rebus & Sayur Sawi',
        kaloriKkal: 320,
        gulaGram: 2.0,
        proteinGram: 16.0,
        estimasiHarga: 8000,
        kategoriPenyajian: 'masak',
        sugarGrade: 'B',
        sumberGizi: 'TKPI Kemenkes RI',
      ),
      MealPlanSlotItem(
        id: 1002,
        namaMenu: 'Telur Dadar Sayur + Nasi Merah 1/2 Porsi',
        kaloriKkal: 340,
        gulaGram: 1.0,
        proteinGram: 15.0,
        estimasiHarga: 9000,
        kategoriPenyajian: 'masak',
        sugarGrade: 'A',
        sumberGizi: 'TKPI Kemenkes RI',
      ),
      MealPlanSlotItem(
        id: 1003,
        namaMenu: 'Lontong Sayur Nangka (Kuah Tipis) + Telur',
        kaloriKkal: 360,
        gulaGram: 3.5,
        proteinGram: 12.0,
        estimasiHarga: 10000,
        kategoriPenyajian: 'beli_sehat',
        sugarGrade: 'B',
        sumberGizi: 'TKPI Kemenkes RI & Sajian Lokal Padang',
      ),
    ],
    'siang': <MealPlanSlotItem>[
      MealPlanSlotItem(
        id: 2001,
        namaMenu: 'Nasi 1 Porsi + Ayam Pop Tanpa Kulit + Daun Singkong',
        kaloriKkal: 480,
        gulaGram: 1.5,
        proteinGram: 32.0,
        estimasiHarga: 16000,
        kategoriPenyajian: 'beli_sehat',
        sugarGrade: 'B',
        sumberGizi: 'TKPI Kemenkes RI & Sajian Lokal Padang',
      ),
      MealPlanSlotItem(
        id: 2002,
        namaMenu: 'Asam Padeh Ikan Tongkol + Nasi Putih + Timun',
        kaloriKkal: 440,
        gulaGram: 1.0,
        proteinGram: 30.0,
        estimasiHarga: 15000,
        kategoriPenyajian: 'beli_sehat',
        sugarGrade: 'A',
        sumberGizi: 'TKPI Kemenkes RI & Sajian Lokal Padang',
      ),
      MealPlanSlotItem(
        id: 2003,
        namaMenu: 'Ikan Bakar Padang + Lalapan + Sambal Ijo Tipis',
        kaloriKkal: 465,
        gulaGram: 2.5,
        proteinGram: 31.0,
        estimasiHarga: 18000,
        kategoriPenyajian: 'beli_sehat',
        sugarGrade: 'B',
        sumberGizi: 'TKPI Kemenkes RI & Sajian Lokal Padang',
      ),
    ],
    'malam': <MealPlanSlotItem>[
      MealPlanSlotItem(
        id: 3001,
        namaMenu: 'Soto Padang Kuah Bening (Tanpa Kerupuk Berlebih)',
        kaloriKkal: 330,
        gulaGram: 2.0,
        proteinGram: 24.0,
        estimasiHarga: 12000,
        kategoriPenyajian: 'beli_sehat',
        sugarGrade: 'B',
        sumberGizi: 'TKPI Kemenkes RI & Sajian Lokal Padang',
      ),
      MealPlanSlotItem(
        id: 3002,
        namaMenu: 'Tumis Tempe Tahu Buncis + Nasi 1/2 Porsi',
        kaloriKkal: 310,
        gulaGram: 2.0,
        proteinGram: 19.0,
        estimasiHarga: 9000,
        kategoriPenyajian: 'masak',
        sugarGrade: 'B',
        sumberGizi: 'TKPI Kemenkes RI',
      ),
      MealPlanSlotItem(
        id: 3003,
        namaMenu: 'Sup Dada Ayam Bening + Kentang Rebus',
        kaloriKkal: 295,
        gulaGram: 1.0,
        proteinGram: 27.0,
        estimasiHarga: 11000,
        kategoriPenyajian: 'masak',
        sugarGrade: 'A',
        sumberGizi: 'TKPI Kemenkes RI',
      ),
    ],
    'minuman_camilan': <MealPlanSlotItem>[
      MealPlanSlotItem(
        id: 4001,
        namaMenu: 'Kopi Kawa Daun / Teh Hijau Tawar + Pisang 1 Buah',
        kaloriKkal: 105,
        gulaGram: 8.5,
        proteinGram: 1.5,
        estimasiHarga: 4000,
        kategoriPenyajian: 'beli_sehat',
        sugarGrade: 'C',
        sumberGizi: 'TKPI Kemenkes RI',
      ),
      MealPlanSlotItem(
        id: 4002,
        namaMenu: 'Air Putih + Pepaya Potong Segar (100 g)',
        kaloriKkal: 46,
        gulaGram: 6.0,
        proteinGram: 0.5,
        estimasiHarga: 3000,
        kategoriPenyajian: 'masak',
        sugarGrade: 'C',
        sumberGizi: 'TKPI Kemenkes RI',
      ),
      MealPlanSlotItem(
        id: 4003,
        namaMenu: 'Teh Tawar Hangat + Telur Rebus 1 Butir',
        kaloriKkal: 75,
        gulaGram: 0.0,
        proteinGram: 6.0,
        estimasiHarga: 3000,
        kategoriPenyajian: 'masak',
        sugarGrade: 'A',
        sumberGizi: 'TKPI Kemenkes RI',
      ),
    ],
  };

  static MealPlanResult generateDemoPreview({
    required int kaloriHarian,
    required int batasGulaGram,
    required int budgetHarian,
    String slot = 'all',
    List<int> excludeMenuIds = const <int>[],
    MealPlanResult? currentPlan,
  }) {
    final Set<int> excluded = excludeMenuIds.toSet();

    MealPlanSlotItem pickFor(String targetSlot) {
      final List<MealPlanSlotItem> pool =
          _demoPool[targetSlot] ?? const <MealPlanSlotItem>[];
      final List<MealPlanSlotItem> candidates = pool
          .where((MealPlanSlotItem item) => !excluded.contains(item.id))
          .toList(growable: false);
      if (candidates.isNotEmpty) {
        return candidates.first;
      }
      return pool.first;
    }

    if (slot != 'all' && currentPlan != null) {
      return currentPlan.mergeSlot(slot: slot, newItem: pickFor(slot));
    }

    final Map<String, MealPlanSlotItem?> plan = <String, MealPlanSlotItem?>{
      for (final String s in MealPlanResult.slotOrder) s: pickFor(s),
    };

    return MealPlanResult(
      target: MealPlanTarget(
        kaloriHarian: kaloriHarian,
        batasGulaGram: batasGulaGram,
        budgetHarian: budgetHarian,
      ),
      plan: plan,
      summary: MealPlanSummary.compute(
        plan: plan,
        batasGulaGram: batasGulaGram,
      ),
      isDemoPreview: true,
    );
  }
}
