import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/article_item.dart';
import '../models/weekly_trend.dart';

class ArticlesPayload {
  const ArticlesPayload({
    required this.categories,
    required this.articles,
  });

  final List<String> categories;
  final List<ArticleItem> articles;
}

class HabitsService {
  const HabitsService(this._apiClient);

  final ApiClient _apiClient;

  Future<ArticlesPayload> fetchArticles({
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

    final Map<String, dynamic> response = await _apiClient.get(
      '/articles',
      queryParameters: query,
    );

    final Object? data = response['data'];
    if (data is Map<String, dynamic>) {
      final List<String> categories = data['categories'] is List<dynamic>
          ? (data['categories'] as List<dynamic>)
              .whereType<String>()
              .toList(growable: false)
          : const <String>[];

      final List<ArticleItem> articles = data['articles'] is List<dynamic>
          ? (data['articles'] as List<dynamic>)
              .whereType<Map<String, dynamic>>()
              .map(ArticleItem.fromJson)
              .toList(growable: false)
          : const <ArticleItem>[];

      return ArticlesPayload(
        categories: categories,
        articles: articles,
      );
    }

    throw const ApiException(
      message: 'Format daftar artikel tidak sesuai dari server.',
    );
  }

  Future<WeeklyTrend> fetchWeeklyTrend() async {
    final Map<String, dynamic> response = await _apiClient.get(
      '/trends/weekly',
      requiresAuth: true,
    );

    final Object? data = response['data'];
    if (data is Map<String, dynamic>) {
      return WeeklyTrend.fromJson(data);
    }

    throw const ApiException(
      message: 'Format tren mingguan tidak sesuai dari server.',
    );
  }
}
