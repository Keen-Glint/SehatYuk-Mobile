import '../../compare/models/menu_item.dart';

class ReadinessSummary {
  const ReadinessSummary({
    required this.statusCode,
    required this.headline,
    required this.description,
  });

  final String statusCode;
  final String headline;
  final String description;

  factory ReadinessSummary.fromJson(Map<String, dynamic> json) {
    return ReadinessSummary(
      statusCode: (json['status_code'] as String?)?.trim() ?? '',
      headline: (json['headline'] as String?)?.trim() ?? '',
      description: (json['description'] as String?)?.trim() ?? '',
    );
  }
}

class RecommendationResult {
  const RecommendationResult({
    required this.budgetStatus,
    required this.sisaAnggaran,
    required this.primaryTier,
    required this.readiness,
    required this.tier1SiapMasak,
    required this.tier2BeliTambahan,
    required this.tier3TerpaksaBeli,
  });

  final String budgetStatus; // 'safe' | 'survival_mode' | 'over_budget'
  final int sisaAnggaran;
  final String primaryTier; // 'tier_1' | 'tier_2' | 'tier_3'
  final ReadinessSummary readiness;
  final List<MenuItem> tier1SiapMasak;
  final List<MenuItem> tier2BeliTambahan;
  final List<MenuItem> tier3TerpaksaBeli;

  int get totalCount =>
      tier1SiapMasak.length +
      tier2BeliTambahan.length +
      tier3TerpaksaBeli.length;

  factory RecommendationResult.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> readinessJson =
        json['readiness'] is Map<String, dynamic>
            ? json['readiness'] as Map<String, dynamic>
            : const <String, dynamic>{};

    final Map<String, dynamic> tiersJson =
        json['tiers'] is Map<String, dynamic>
            ? json['tiers'] as Map<String, dynamic>
            : const <String, dynamic>{};

    final String fallbackNotice =
        (json['fallback_notice'] as String?)?.trim() ?? '';
    final String primaryTier =
        (json['primary_tier'] as String?)?.trim() ?? 'tier_3';
    final List<MenuItem> tier1 = _parseMenuList(
      tiersJson['tier_1_bikin_sendiri'] ?? tiersJson['tier_1_siap_masak'],
    );
    final List<MenuItem> tier2 = _parseMenuList(
      tiersJson['tier_2_tambah_bahan'] ?? tiersJson['tier_2_beli_tambahan'],
    );
    final List<MenuItem> tier3 = _parseMenuList(
      tiersJson['tier_3_beli_sehat'] ?? tiersJson['tier_3_terpaksa_beli'],
    );

    final ReadinessSummary readiness = readinessJson.isNotEmpty
        ? ReadinessSummary.fromJson(readinessJson)
        : ReadinessSummary(
            statusCode: primaryTier,
            headline: switch (primaryTier) {
              'tier_1' => 'Siap Masak dari Stokmu (${tier1.length} menu)',
              'tier_2' => 'Butuh Tambah Sedikit Bahan (${tier2.length} menu)',
              _ => 'Rekomendasi Beli Sehat (${tier3.length} menu)',
            },
            description: fallbackNotice.isNotEmpty
                ? fallbackNotice
                : 'Ditemukan ${tier1.length} menu siap masak, ${tier2.length} menu tambah bahan, dan ${tier3.length} opsi beli sehat.',
          );

    return RecommendationResult(
      budgetStatus: (json['budget_status'] as String?)?.trim() ?? 'safe',
      sisaAnggaran: _asInt(json['sisa_anggaran']),
      primaryTier: primaryTier,
      readiness: readiness,
      tier1SiapMasak: tier1,
      tier2BeliTambahan: tier2,
      tier3TerpaksaBeli: tier3,
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static List<MenuItem> _parseMenuList(Object? raw) {
    if (raw is List<dynamic>) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(MenuItem.fromJson)
          .toList(growable: false);
    }
    return const <MenuItem>[];
  }
}
