class TrendTargets {
  const TrendTargets({
    required this.targetAirMl,
    required this.targetTidurJam,
    required this.budgetHarianDefault,
  });

  final int targetAirMl;
  final double targetTidurJam;
  final int budgetHarianDefault;

  factory TrendTargets.fromJson(Map<String, dynamic> json) {
    return TrendTargets(
      targetAirMl: _toInt(json['target_air_ml'], fallback: 2000),
      targetTidurJam: _toDouble(json['target_tidur_jam'], fallback: 7.5),
      budgetHarianDefault:
          _toInt(json['budget_harian_default'], fallback: 25000),
    );
  }
}

class TrendSummary {
  const TrendSummary({
    required this.loggedDays,
    required this.avgAirMl,
    required this.avgTidurJam,
    required this.totalAktivitasMenit,
    required this.totalPengeluaran7Hari,
  });

  final int loggedDays;
  final int avgAirMl;
  final double avgTidurJam;
  final int totalAktivitasMenit;
  final int totalPengeluaran7Hari;

  factory TrendSummary.fromJson(Map<String, dynamic> json) {
    return TrendSummary(
      loggedDays: _toInt(json['logged_days']),
      avgAirMl: _toInt(json['avg_air_ml']),
      avgTidurJam: _toDouble(json['avg_tidur_jam']),
      totalAktivitasMenit: _toInt(json['total_aktivitas_menit']),
      totalPengeluaran7Hari: _toInt(json['total_pengeluaran_7_hari']),
    );
  }
}

class TrendDay {
  const TrendDay({
    required this.tanggal,
    required this.label,
    required this.airMl,
    required this.durasiTidur,
    required this.aktivitasMenit,
    required this.budgetAwal,
    required this.totalPengeluaran,
    required this.sisaAnggaran,
    required this.budgetStatus,
    required this.hasLog,
  });

  final String tanggal;
  final String label;
  final int airMl;
  final double durasiTidur;
  final int aktivitasMenit;
  final int budgetAwal;
  final int totalPengeluaran;
  final int sisaAnggaran;
  final String budgetStatus;
  final bool hasLog;

  factory TrendDay.fromJson(Map<String, dynamic> json) {
    return TrendDay(
      tanggal: (json['tanggal'] as String?)?.trim() ?? '',
      label: (json['label'] as String?)?.trim() ?? '',
      airMl: _toInt(json['air_ml']),
      durasiTidur: _toDouble(json['durasi_tidur']),
      aktivitasMenit: _toInt(json['aktivitas_menit']),
      budgetAwal: _toInt(json['budget_awal']),
      totalPengeluaran: _toInt(json['total_pengeluaran']),
      sisaAnggaran: _toInt(json['sisa_anggaran']),
      budgetStatus: (json['budget_status'] as String?)?.trim() ?? 'safe',
      hasLog: json['has_log'] == true,
    );
  }
}

class RadarCard {
  const RadarCard({
    required this.code,
    required this.tone,
    required this.title,
    required this.message,
  });

  final String code;
  final String tone; // 'info' | 'amber' | 'neutral' | 'success'
  final String title;
  final String message;

  factory RadarCard.fromJson(Map<String, dynamic> json) {
    return RadarCard(
      code: (json['code'] as String?)?.trim() ?? '',
      tone: (json['tone'] as String?)?.trim() ?? 'neutral',
      title: (json['title'] as String?)?.trim() ?? '',
      message: (json['message'] as String?)?.trim() ?? '',
    );
  }
}

class WeeklyTrend {
  const WeeklyTrend({
    required this.userName,
    required this.targets,
    required this.summary,
    required this.days,
    required this.radarCards,
  });

  final String userName;
  final TrendTargets targets;
  final TrendSummary summary;
  final List<TrendDay> days;
  final List<RadarCard> radarCards;

  factory WeeklyTrend.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> targetsJson =
        json['targets'] is Map<String, dynamic>
            ? json['targets'] as Map<String, dynamic>
            : const <String, dynamic>{};

    final Map<String, dynamic> summaryJson =
        json['summary'] is Map<String, dynamic>
            ? json['summary'] as Map<String, dynamic>
            : const <String, dynamic>{};

    final List<TrendDay> days = json['days'] is List<dynamic>
        ? (json['days'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(TrendDay.fromJson)
            .toList(growable: false)
        : const <TrendDay>[];

    final List<RadarCard> cards = json['radar_cards'] is List<dynamic>
        ? (json['radar_cards'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(RadarCard.fromJson)
            .toList(growable: false)
        : const <RadarCard>[];

    return WeeklyTrend(
      userName: (json['user_name'] as String?)?.trim() ?? '',
      targets: TrendTargets.fromJson(targetsJson),
      summary: TrendSummary.fromJson(summaryJson),
      days: days,
      radarCards: cards,
    );
  }
}

int _toInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _toDouble(Object? value, {double fallback = 0.0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}
