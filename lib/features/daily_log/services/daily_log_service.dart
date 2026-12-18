import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/nutrition_utils.dart';
import '../../habits/models/weekly_trend.dart';
import '../models/daily_log_models.dart';

class DailyLogValidationException implements Exception {
  const DailyLogValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DailyLogService {
  const DailyLogService(this._apiClient);

  static const String _storagePrefix = 'sehatyuk_daily_log_v1_';
  static const Set<String> validWaktuMakan = <String>{
    'pagi',
    'siang',
    'malam',
    'minuman_camilan',
    'camilan',
  };

  final ApiClient _apiClient;

  static String todayDateKey([DateTime? now]) {
    final DateTime date = now ?? DateTime.now();
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Evaluasi Radar Diet & Kebiasaan non-diagnostik (FR-09 BRD v3.0):
  /// - Gula harian >= 80% batas harian (menampilkan gram & sdt)
  /// - Air minum < 50% target setelah pukul 15.00
  /// - Durasi tidur < target tidur pribadi
  /// - Belum ada catatan makan hari ini
  static List<RadarCard> evaluateLocalRadar({
    required DailyLogRecord record,
    int targetAirMl = 2000,
    double targetTidurJam = 7.5,
    int batasGulaGram = 50,
    DateTime? now,
  }) {
    final DateTime clock = now ?? DateTime.now();
    final List<RadarCard> cards = <RadarCard>[];

    if (batasGulaGram > 0 && record.totalGulaGram >= (batasGulaGram * 0.8)) {
      final bool exceeded = record.totalGulaGram > batasGulaGram;
      cards.add(
        RadarCard(
          code: exceeded ? 'sugar_exceeded' : 'sugar_warning',
          tone: 'amber',
          title: exceeded
              ? 'Asupan Gula Melewati Batas Harian'
              : 'Asupan Gula Mendekati Batas Harian',
          message:
              'Total gula hari ini ${NutritionCalculator.formatSugarWithTeaspoons(record.totalGulaGram)} dari batas ${NutritionCalculator.formatSugarWithTeaspoons(batasGulaGram.toDouble())}. Coba pilih air putih atau menu rendah gula di waktu makan berikutnya.',
        ),
      );
    }

    if (clock.hour >= 15 &&
        targetAirMl > 0 &&
        record.airMl < (targetAirMl * 0.5)) {
      cards.add(
        RadarCard(
          code: 'hydration_afternoon',
          tone: 'info',
          title: 'Pengingat Asupan Air Minum',
          message:
              'Catatan minummu hari ini ${record.airMl} ml dari target $targetAirMl ml. Sempatkan minum air bertahap sore ini agar target harian lebih dekat.',
        ),
      );
    }

    if (record.durasiTidur < targetTidurJam) {
      cards.add(
        RadarCard(
          code: 'sleep_schedule',
          tone: 'amber',
          title: 'Pengingat Pola Istirahat',
          message:
              'Durasi tidur tercatat ${record.durasiTidur.toStringAsFixed(1)} jam dari target pribadi ${targetTidurJam.toStringAsFixed(1)} jam. Coba siapkan waktu istirahat sedikit lebih awal malam ini.',
        ),
      );
    }

    if (record.foodLogs.isEmpty) {
      cards.add(
        const RadarCard(
          code: 'meal_log_reminder',
          tone: 'neutral',
          title: 'Catatan Makan Hari Ini',
          message:
              'Sudah sempat makan? Catat makananmu jika sudah agar kuota gula, kalori, dan sisa anggaran harian tetap terpantau rapi.',
        ),
      );
    }

    if (cards.isEmpty) {
      cards.add(
        const RadarCard(
          code: 'on_track',
          tone: 'success',
          title: 'Ritme Diet & Kebiasaan Terjaga',
          message:
              'Catatan gula, air minum, tidur, dan makan hari ini sudah terpantau baik. Pertahankan ritme harianmu.',
        ),
      );
    }

    return cards;
  }

  /// Validasi input Food Log sesuai Aturan 5 (Adversarial Cases) & FR-07:
  /// - `harga_aktual = 0` diizinkan (masak sendiri dari stok).
  /// - `harga_aktual < 0` wajib ditolak.
  /// - `porsi <= 0` wajib ditolak.
  /// - `kaloriPerPorsi < 0` atau `gulaPerPorsiGram < 0` wajib ditolak.
  /// - `menu_id == null` dengan `nama_makanan` kosong wajib ditolak.
  static void validateFoodLogInput({
    required int? menuId,
    required String? namaMakanan,
    required String waktuMakan,
    required int hargaAktual,
    double porsi = 1.0,
    int kaloriPerPorsi = 0,
    double gulaPerPorsiGram = 0.0,
  }) {
    if (hargaAktual < 0) {
      throw const DailyLogValidationException(
        'Harga aktual tidak boleh negatif. Masukkan 0 jika memasak dari stok sendiri.',
      );
    }

    if (porsi <= 0) {
      throw const DailyLogValidationException(
        'Porsi harus lebih dari 0 (misal 0.5, 1, atau 2).',
      );
    }

    if (kaloriPerPorsi < 0 || gulaPerPorsiGram < 0) {
      throw const DailyLogValidationException(
        'Nilai kalori dan gula per porsi tidak boleh negatif.',
      );
    }

    if (menuId == null && (namaMakanan == null || namaMakanan.trim().isEmpty)) {
      throw const DailyLogValidationException(
        'Nama makanan wajib diisi jika tidak memilih dari katalog menu.',
      );
    }

    if (!validWaktuMakan.contains(waktuMakan)) {
      throw const DailyLogValidationException(
        'Waktu makan tidak valid. Pilih pagi, siang, malam, atau minuman_camilan.',
      );
    }
  }

  static void validateIngredientsSlugs(List<String> slugs) {
    for (final String slug in slugs) {
      if (!MasterSlugs.validIngredientSlugs.contains(slug)) {
        throw DailyLogValidationException(
          'Slug bahan "$slug" tidak termasuk daftar Master Slug baku.',
        );
      }
    }
  }

  Future<DailyLogRecord> loadToday({
    bool isAuthenticated = false,
    int defaultBudget = 25000,
    DateTime? now,
  }) async {
    final String dateKey = todayDateKey(now);

    if (isAuthenticated) {
      try {
        final Map<String, dynamic> response = await _apiClient.get(
          '/daily-logs/today',
          requiresAuth: true,
        );
        final Object? data = response['data'];
        if (data is Map<String, dynamic>) {
          final DailyLogRecord remote =
              DailyLogRecord.fromJson(data, isLocalOnly: false);
          await _saveLocal(remote);
          return remote;
        }
      } on ApiException catch (error) {
        if (error.statusCode != 404 && error.statusCode != null) {
          rethrow;
        }
      }
    }

    return _loadLocal(dateKey, defaultBudget: defaultBudget);
  }

  Future<DailyLogRecord> saveCheckIn({
    required DailyLogRecord record,
    bool isAuthenticated = false,
  }) async {
    if (record.airMl < 0 ||
        record.durasiTidur < 0 ||
        record.aktivitasMenit < 0 ||
        record.budgetAwal < 0) {
      throw const DailyLogValidationException(
        'Nilai air minum, tidur, aktivitas, dan anggaran awal tidak boleh negatif.',
      );
    }
    if (record.beratBadanHariIni != null &&
        (record.beratBadanHariIni! < 25 || record.beratBadanHariIni! > 250)) {
      throw const DailyLogValidationException(
        'Berat badan harian harus berada di rentang 25–250 kg.',
      );
    }

    validateIngredientsSlugs(record.bahanTersedia);

    if (isAuthenticated) {
      try {
        final Map<String, dynamic> response = await _apiClient.put(
          '/daily-logs/today',
          body: <String, Object?>{
            'tanggal': record.tanggal,
            'berat_badan_hari_ini': record.beratBadanHariIni,
            'air_ml': record.airMl,
            'durasi_tidur': record.durasiTidur,
            'aktivitas_menit': record.aktivitasMenit,
            'budget_awal': record.budgetAwal,
            'bahan_tersedia': record.bahanTersedia,
          },
          requiresAuth: true,
        );
        final Object? data = response['data'];
        if (data is Map<String, dynamic>) {
          final DailyLogRecord remote =
              DailyLogRecord.fromJson(data, isLocalOnly: false);
          await _saveLocal(remote);
          return remote;
        }
      } on ApiException catch (error) {
        if (error.statusCode != 404 && error.statusCode != null) {
          rethrow;
        }
      }
    }

    final DailyLogRecord localRecord = record.copyWith(isLocalOnly: true);
    await _saveLocal(localRecord);
    return localRecord;
  }

  Future<DailyLogRecord> addFoodLog({
    required DailyLogRecord currentRecord,
    required int? menuId,
    required String? namaMakanan,
    required String waktuMakan,
    required int hargaAktual,
    double porsi = 1.0,
    int kaloriPerPorsi = 0,
    double gulaPerPorsiGram = 0.0,
    bool isAuthenticated = false,
  }) async {
    validateFoodLogInput(
      menuId: menuId,
      namaMakanan: namaMakanan,
      waktuMakan: waktuMakan,
      hargaAktual: hargaAktual,
      porsi: porsi,
      kaloriPerPorsi: kaloriPerPorsi,
      gulaPerPorsiGram: gulaPerPorsiGram,
    );

    final int kaloriAktual = (kaloriPerPorsi * porsi).round();
    final double gulaAktual =
        double.parse((gulaPerPorsiGram * porsi).toStringAsFixed(1));

    if (isAuthenticated) {
      try {
        final Map<String, dynamic> response = await _apiClient.post(
          '/food-logs',
          body: <String, Object?>{
            'tanggal': currentRecord.tanggal,
            'menu_id': menuId,
            'nama_makanan': namaMakanan?.trim(),
            'waktu_makan': waktuMakan,
            'porsi': porsi,
            'kalori_aktual': kaloriAktual,
            'gula_aktual_gram': gulaAktual,
            'harga_aktual': hargaAktual,
          },
          requiresAuth: true,
        );
        final Object? data = response['data'];
        if (data is Map<String, dynamic>) {
          final FoodLogEntry entry = FoodLogEntry.fromJson(data);
          final DailyLogRecord updated = currentRecord.copyWith(
            foodLogs: <FoodLogEntry>[...currentRecord.foodLogs, entry],
            isLocalOnly: false,
          );
          await _saveLocal(updated);
          return updated;
        }
      } on ApiException catch (error) {
        if (error.statusCode != 404 && error.statusCode != null) {
          rethrow;
        }
      }
    }

    final FoodLogEntry localEntry = FoodLogEntry(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      menuId: menuId,
      namaMakanan: namaMakanan?.trim(),
      waktuMakan: waktuMakan,
      porsi: porsi,
      kaloriAktual: kaloriAktual,
      gulaAktualGram: gulaAktual,
      hargaAktual: hargaAktual,
      createdAt: DateTime.now().toIso8601String(),
    );

    final DailyLogRecord updated = currentRecord.copyWith(
      foodLogs: <FoodLogEntry>[...currentRecord.foodLogs, localEntry],
      isLocalOnly: true,
    );
    await _saveLocal(updated);
    return updated;
  }

  Future<DailyLogRecord> deleteFoodLog({
    required DailyLogRecord currentRecord,
    required String entryId,
    bool isAuthenticated = false,
  }) async {
    if (isAuthenticated && !entryId.startsWith('local_')) {
      try {
        await _apiClient.delete(
          '/food-logs/$entryId',
          requiresAuth: true,
        );
      } on ApiException catch (error) {
        if (error.statusCode != 404 && error.statusCode != null) {
          rethrow;
        }
      }
    }

    final List<FoodLogEntry> remaining = currentRecord.foodLogs
        .where((FoodLogEntry item) => item.id != entryId)
        .toList(growable: false);

    final DailyLogRecord updated = currentRecord.copyWith(foodLogs: remaining);
    await _saveLocal(updated);
    return updated;
  }

  Future<DailyLogRecord> _loadLocal(
    String dateKey, {
    required int defaultBudget,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString('$_storagePrefix$dateKey');
    if (raw == null || raw.trim().isEmpty) {
      return DailyLogRecord.emptyForDate(
        dateKey,
        defaultBudget: defaultBudget,
        isLocalOnly: true,
      );
    }

    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return DailyLogRecord.fromJson(decoded, isLocalOnly: true);
      }
    } on FormatException {
      return DailyLogRecord.emptyForDate(
        dateKey,
        defaultBudget: defaultBudget,
        isLocalOnly: true,
      );
    }

    return DailyLogRecord.emptyForDate(
      dateKey,
      defaultBudget: defaultBudget,
      isLocalOnly: true,
    );
  }

  Future<void> _saveLocal(DailyLogRecord record) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_storagePrefix${record.tanggal}',
      jsonEncode(record.toJson()),
    );
  }
}
