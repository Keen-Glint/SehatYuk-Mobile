class FoodLogEntry {
  const FoodLogEntry({
    required this.id,
    required this.waktuMakan,
    required this.hargaAktual,
    this.menuId,
    this.namaMakanan,
    this.porsi = 1.0,
    this.kaloriAktual = 0,
    this.gulaAktualGram = 0.0,
    this.createdAt,
  });

  final String id;
  final int? menuId;
  final String? namaMakanan;
  final String waktuMakan; // 'pagi' | 'siang' | 'malam' | 'minuman_camilan' | 'camilan'
  final double porsi;
  final int kaloriAktual;
  final double gulaAktualGram;
  final int hargaAktual;
  final String? createdAt;

  String get displayName {
    if (namaMakanan != null && namaMakanan!.trim().isNotEmpty) {
      return namaMakanan!.trim();
    }
    if (menuId != null) {
      return 'Menu #$menuId';
    }
    return 'Catatan Makan';
  }

  String get waktuMakanLabel => switch (waktuMakan) {
        'pagi' => 'Sarapan',
        'siang' => 'Makan Siang',
        'malam' => 'Makan Malam',
        'minuman_camilan' || 'camilan' => 'Minuman / Camilan',
        _ => waktuMakan,
      };

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'menu_id': menuId,
        'nama_makanan': namaMakanan,
        'waktu_makan': waktuMakan,
        'porsi': porsi,
        'kalori_aktual': kaloriAktual,
        'gula_aktual_gram': gulaAktualGram,
        'harga_aktual': hargaAktual,
        'created_at': createdAt,
      };

  factory FoodLogEntry.fromJson(Map<String, dynamic> json) {
    return FoodLogEntry(
      id: '${json['id'] ?? ''}',
      menuId: _parseNullableInt(json['menu_id']),
      namaMakanan: (json['nama_makanan'] as String?)?.trim(),
      waktuMakan: (json['waktu_makan'] as String?)?.trim() ?? 'siang',
      porsi: _parseDouble(json['porsi'], fallback: 1.0),
      kaloriAktual: _parseInt(json['kalori_aktual']),
      gulaAktualGram: _parseDouble(json['gula_aktual_gram']),
      hargaAktual: _parseInt(json['harga_aktual']),
      createdAt: (json['created_at'] as String?)?.trim(),
    );
  }
}

class DailyLogRecord {
  const DailyLogRecord({
    required this.tanggal,
    required this.airMl,
    required this.durasiTidur,
    required this.aktivitasMenit,
    required this.budgetAwal,
    required this.bahanTersedia,
    required this.foodLogs,
    this.beratBadanHariIni,
    this.isLocalOnly = false,
  });

  final String tanggal; // YYYY-MM-DD
  final double? beratBadanHariIni;
  final int airMl;
  final double durasiTidur;
  final int aktivitasMenit;
  final int budgetAwal;
  final List<String> bahanTersedia;
  final List<FoodLogEntry> foodLogs;
  final bool isLocalOnly;

  int get totalPengeluaran => foodLogs.fold<int>(
        0,
        (int sum, FoodLogEntry item) => sum + item.hargaAktual,
      );

  int get totalKalori => foodLogs.fold<int>(
        0,
        (int sum, FoodLogEntry item) => sum + item.kaloriAktual,
      );

  double get totalGulaGram => double.parse(
        foodLogs
            .fold<double>(
              0.0,
              (double sum, FoodLogEntry item) => sum + item.gulaAktualGram,
            )
            .toStringAsFixed(1),
      );

  /// Sisa anggaran tampil jujur (boleh negatif saat over_budget, tidak dipaksa 0).
  int get sisaAnggaran => budgetAwal - totalPengeluaran;

  String get budgetStatus {
    if (sisaAnggaran < 0) return 'over_budget';
    if (sisaAnggaran < 15000) return 'survival_mode';
    return 'safe';
  }

  /// Status kuota gizi (FR-08): 'aman' (< 80%), 'waspada' (80%–100%), 'melewati_batas' (> 100%).
  static String resolveQuotaStatus(double consumed, double limit) {
    if (limit <= 0) return 'aman';
    if (consumed > limit) return 'melewati_batas';
    if (consumed >= limit * 0.8) return 'waspada';
    return 'aman';
  }

  DailyLogRecord copyWith({
    String? tanggal,
    double? beratBadanHariIni,
    int? airMl,
    double? durasiTidur,
    int? aktivitasMenit,
    int? budgetAwal,
    List<String>? bahanTersedia,
    List<FoodLogEntry>? foodLogs,
    bool? isLocalOnly,
  }) {
    return DailyLogRecord(
      tanggal: tanggal ?? this.tanggal,
      beratBadanHariIni: beratBadanHariIni ?? this.beratBadanHariIni,
      airMl: airMl ?? this.airMl,
      durasiTidur: durasiTidur ?? this.durasiTidur,
      aktivitasMenit: aktivitasMenit ?? this.aktivitasMenit,
      budgetAwal: budgetAwal ?? this.budgetAwal,
      bahanTersedia: bahanTersedia ?? this.bahanTersedia,
      foodLogs: foodLogs ?? this.foodLogs,
      isLocalOnly: isLocalOnly ?? this.isLocalOnly,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'tanggal': tanggal,
        'berat_badan_hari_ini': beratBadanHariIni,
        'air_ml': airMl,
        'durasi_tidur': durasiTidur,
        'aktivitas_menit': aktivitasMenit,
        'budget_awal': budgetAwal,
        'bahan_tersedia': bahanTersedia,
        'food_logs':
            foodLogs.map((FoodLogEntry item) => item.toJson()).toList(),
      };

  factory DailyLogRecord.emptyForDate(
    String tanggal, {
    int defaultBudget = 25000,
    bool isLocalOnly = true,
  }) {
    return DailyLogRecord(
      tanggal: tanggal,
      airMl: 0,
      durasiTidur: 0.0,
      aktivitasMenit: 0,
      budgetAwal: defaultBudget,
      bahanTersedia: const <String>[],
      foodLogs: const <FoodLogEntry>[],
      isLocalOnly: isLocalOnly,
    );
  }

  factory DailyLogRecord.fromJson(
    Map<String, dynamic> json, {
    bool isLocalOnly = false,
  }) {
    final List<String> ingredients = json['bahan_tersedia'] is List<dynamic>
        ? (json['bahan_tersedia'] as List<dynamic>)
            .whereType<String>()
            .toList(growable: false)
        : const <String>[];

    final List<FoodLogEntry> logs = json['food_logs'] is List<dynamic>
        ? (json['food_logs'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(FoodLogEntry.fromJson)
            .toList(growable: false)
        : const <FoodLogEntry>[];

    return DailyLogRecord(
      tanggal: (json['tanggal'] as String?)?.trim() ?? '',
      beratBadanHariIni: _parseNullableDouble(json['berat_badan_hari_ini']),
      airMl: _parseInt(json['air_ml']),
      durasiTidur: _parseDouble(json['durasi_tidur']),
      aktivitasMenit: _parseInt(json['aktivitas_menit']),
      budgetAwal: _parseInt(json['budget_awal'], fallback: 25000),
      bahanTersedia: ingredients,
      foodLogs: logs,
      isLocalOnly: isLocalOnly,
    );
  }
}

int _parseInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? _parseNullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double _parseDouble(Object? value, {double fallback = 0.0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

double? _parseNullableDouble(Object? value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}
