class FoodLogEntry {
  const FoodLogEntry({
    required this.id,
    required this.waktuMakan,
    required this.hargaAktual,
    this.menuId,
    this.namaMakanan,
    this.createdAt,
  });

  final String id;
  final int? menuId;
  final String? namaMakanan;
  final String waktuMakan; // 'pagi' | 'siang' | 'malam' | 'camilan'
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
        'camilan' => 'Camilan / Minuman',
        _ => waktuMakan,
      };

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'menu_id': menuId,
        'nama_makanan': namaMakanan,
        'waktu_makan': waktuMakan,
        'harga_aktual': hargaAktual,
        'created_at': createdAt,
      };

  factory FoodLogEntry.fromJson(Map<String, dynamic> json) {
    return FoodLogEntry(
      id: '${json['id'] ?? ''}',
      menuId: _parseNullableInt(json['menu_id']),
      namaMakanan: (json['nama_makanan'] as String?)?.trim(),
      waktuMakan: (json['waktu_makan'] as String?)?.trim() ?? 'siang',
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
    this.isLocalOnly = false,
  });

  final String tanggal; // YYYY-MM-DD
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

  /// Sisa anggaran tampil jujur (boleh negatif saat over_budget, tidak dipaksa 0).
  int get sisaAnggaran => budgetAwal - totalPengeluaran;

  String get budgetStatus {
    if (sisaAnggaran < 0) return 'over_budget';
    if (sisaAnggaran < 15000) return 'survival_mode';
    return 'safe';
  }

  DailyLogRecord copyWith({
    String? tanggal,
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
