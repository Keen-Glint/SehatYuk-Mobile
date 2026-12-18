import '../../compare/models/menu_item.dart';
import '../../habits/models/article_item.dart';

class HomeStats {
  const HomeStats({
    required this.totalMenuAktif,
    required this.totalMenuMasak,
    required this.totalMenuWarteg,
    required this.totalArtikelTerbit,
    required this.batasTanggalTua,
  });

  final int totalMenuAktif;
  final int totalMenuMasak;
  final int totalMenuWarteg;
  final int totalArtikelTerbit;
  final int batasTanggalTua;

  factory HomeStats.fromJson(Map<String, dynamic> json) {
    final int totalAktif = _asInt(json['total_menu_aktif']);
    final int totalMasak = _asInt(json['total_menu_masak']);
    final int derivedBeli =
        totalAktif >= totalMasak ? (totalAktif - totalMasak) : 0;
    final int totalWarteg = json.containsKey('total_menu_warteg')
        ? _asInt(json['total_menu_warteg'])
        : json.containsKey('total_menu_beli_sehat')
            ? _asInt(json['total_menu_beli_sehat'])
            : derivedBeli;

    return HomeStats(
      totalMenuAktif: totalAktif,
      totalMenuMasak: totalMasak,
      totalMenuWarteg: totalWarteg,
      totalArtikelTerbit: _asInt(json['total_artikel_terbit']),
      batasTanggalTua: _asInt(json['batas_tanggal_tua'], fallback: 15000),
    );
  }

  static int _asInt(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }
}

class HomeSummary {
  const HomeSummary({
    required this.stats,
    required this.featuredMenus,
    required this.latestArticles,
  });

  final HomeStats stats;
  final List<MenuItem> featuredMenus;
  final List<ArticleItem> latestArticles;

  factory HomeSummary.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> statsJson =
        json['stats'] is Map<String, dynamic>
            ? json['stats'] as Map<String, dynamic>
            : const <String, dynamic>{};

    final List<MenuItem> menus = json['featured_menus'] is List<dynamic>
        ? (json['featured_menus'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(MenuItem.fromJson)
            .toList(growable: false)
        : const <MenuItem>[];

    final List<ArticleItem> articles = json['latest_articles'] is List<dynamic>
        ? (json['latest_articles'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(ArticleItem.fromJson)
            .toList(growable: false)
        : const <ArticleItem>[];

    return HomeSummary(
      stats: HomeStats.fromJson(statsJson),
      featuredMenus: menus,
      latestArticles: articles,
    );
  }
}
