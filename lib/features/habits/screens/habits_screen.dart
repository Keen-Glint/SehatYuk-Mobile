import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/state/auth_controller.dart';
import '../models/article_item.dart';
import '../models/weekly_trend.dart';
import '../services/habits_service.dart';
import '../widgets/article_detail_sheet.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({
    super.key,
    required this.habitsService,
    required this.authController,
    required this.onOpenAuth,
  });

  final HabitsService habitsService;
  final AuthController authController;
  final VoidCallback onOpenAuth;

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<String> _categories = const <String>[];
  String? _selectedCategory;
  List<ArticleItem> _articles = const <ArticleItem>[];
  bool _isLoadingArticles = true;
  String? _articlesError;

  WeeklyTrend? _weeklyTrend;
  bool _isLoadingTrend = false;
  String? _trendError;
  bool _wasAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _wasAuthenticated = widget.authController.isAuthenticated;
    widget.authController.addListener(_handleAuthChanged);
    _loadArticles();
    if (_wasAuthenticated) {
      _loadWeeklyTrend();
    }
  }

  @override
  void dispose() {
    widget.authController.removeListener(_handleAuthChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _handleAuthChanged() {
    final bool isAuthed = widget.authController.isAuthenticated;
    if (isAuthed && !_wasAuthenticated) {
      _wasAuthenticated = true;
      _loadWeeklyTrend();
    } else if (!isAuthed && _wasAuthenticated) {
      _wasAuthenticated = false;
      setState(() {
        _weeklyTrend = null;
        _trendError = null;
        _isLoadingTrend = false;
      });
    }
  }

  Future<void> _loadAll() async {
    await Future.wait<void>(<Future<void>>[
      _loadArticles(),
      if (widget.authController.isAuthenticated) _loadWeeklyTrend(),
    ]);
  }

  Future<void> _loadArticles() async {
    setState(() {
      _isLoadingArticles = true;
      _articlesError = null;
    });

    try {
      final ArticlesPayload payload = await widget.habitsService.fetchArticles(
        search: _searchController.text,
        kategori: _selectedCategory,
      );
      if (!mounted) return;
      setState(() {
        _categories = payload.categories;
        _articles = payload.articles;
        _isLoadingArticles = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _articlesError = error.message;
        _isLoadingArticles = false;
      });
    }
  }

  Future<void> _loadWeeklyTrend() async {
    setState(() {
      _isLoadingTrend = true;
      _trendError = null;
    });

    try {
      final WeeklyTrend trend = await widget.habitsService.fetchWeeklyTrend();
      if (!mounted) return;
      setState(() {
        _weeklyTrend = trend;
        _isLoadingTrend = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _trendError = error.message;
        _isLoadingTrend = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (BuildContext context, _) {
        return RefreshIndicator(
          onRefresh: _loadAll,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              _buildTrendAndRadarSection(),
              const SizedBox(height: 22),
              _buildArticlesSection(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTrendAndRadarSection() {
    if (!widget.authController.isAuthenticated) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const StatusBadge(
                label: 'Radar Kebiasaan & Tren 7 Hari',
                tone: BadgeTone.primary,
              ),
              const SizedBox(height: 10),
              const Text(
                'Pantau Ritme Minum, Tidur, Aktivitas & Anggaranmu',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Masuk dengan akun SehatYuk untuk melihat Radar Kebiasaan non-diagnostik dan grafik tren 7 hari terakhir yang tersinkron dengan Web.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                key: const Key('habits_login_cta'),
                onPressed: widget.onOpenAuth,
                icon: const Icon(Icons.login_rounded, size: 18),
                label: const Text('Masuk untuk Lihat Tren'),
              ),
            ],
          ),
        ),
      );
    }

    if (_isLoadingTrend && _weeklyTrend == null) {
      return const Card(
        child: LoadingStateView(message: 'Memuat Radar & Tren 7 Hari...'),
      );
    }

    if (_trendError != null && _weeklyTrend == null) {
      return ErrorStateView(
        title: 'Gagal Memuat Tren Mingguan',
        message: _trendError!,
        onRetry: _loadWeeklyTrend,
      );
    }

    final WeeklyTrend? trend = _weeklyTrend;
    if (trend == null) {
      return EmptyStateView(
        title: 'Belum Ada Data Tren',
        description: 'Mulai catat kebiasaan harian untuk melihat tren 7 hari.',
        actionLabel: 'Muat Ulang',
        onAction: _loadWeeklyTrend,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Radar Kebiasaan Harian (Non-Diagnostik)',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        ...trend.radarCards.map(
          (RadarCard card) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _RadarNoticeCard(card: card),
          ),
        ),
        const SizedBox(height: 10),
        _WeeklySummaryCard(trend: trend),
        const SizedBox(height: 10),
        _WeeklyBarChartCard(days: trend.days, targetAir: trend.targets.targetAirMl),
      ],
    );
  }

  Widget _buildArticlesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Artikel Edukasi Bersumber Resmi',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('articles_search_input'),
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _loadArticles(),
          decoration: InputDecoration(
            hintText: 'Cari topik gizi, air minum, tidur...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              tooltip: 'Cari artikel',
              onPressed: _loadArticles,
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
          ),
        ),
        if (_categories.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                _CategoryChip(
                  label: 'Semua',
                  selected: _selectedCategory == null,
                  onTap: () {
                    setState(() => _selectedCategory = null);
                    _loadArticles();
                  },
                ),
                const SizedBox(width: 8),
                ..._categories.map(
                  (String category) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _CategoryChip(
                      label: category,
                      selected: _selectedCategory == category,
                      onTap: () {
                        setState(() => _selectedCategory = category);
                        _loadArticles();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (_isLoadingArticles)
          const Card(
            child: LoadingStateView(message: 'Memuat artikel edukasi...'),
          )
        else if (_articlesError != null)
          ErrorStateView(
            title: 'Gagal Memuat Artikel',
            message: _articlesError!,
            onRetry: _loadArticles,
          )
        else if (_articles.isEmpty)
          EmptyStateView(
            title: 'Artikel Tidak Ditemukan',
            description: 'Tidak ada artikel yang sesuai dengan pencarian saat ini.',
            actionLabel: 'Reset Pencarian',
            onAction: () {
              _searchController.clear();
              setState(() => _selectedCategory = null);
              _loadArticles();
            },
          )
        else
          ..._articles.map(
            (ArticleItem article) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: InkWell(
                  onTap: () => showArticleDetailSheet(context, article),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        StatusBadge(
                          label: article.kategori,
                          tone: BadgeTone.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          article.judul,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          article.isiKonten,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Sumber: ${article.sumber}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RadarNoticeCard extends StatelessWidget {
  const _RadarNoticeCard({required this.card});

  final RadarCard card;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, Color textColor, IconData icon) =
        switch (card.tone) {
      'success' => (
          AppColors.emeraldBg,
          AppColors.emeraldBorder,
          AppColors.emeraldText,
          Icons.check_circle_outline_rounded,
        ),
      'amber' => (
          AppColors.amberBg,
          AppColors.amberBorder,
          AppColors.amberText,
          Icons.bedtime_outlined,
        ),
      'info' => (
          AppColors.primarySoft,
          AppColors.primaryBorder,
          AppColors.primary,
          Icons.water_drop_outlined,
        ),
      _ => (
          AppColors.surface,
          AppColors.border,
          AppColors.textPrimary,
          Icons.notifications_none_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: textColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  card.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  card.message,
                  style: TextStyle(
                    fontSize: 13,
                    color: textColor,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklySummaryCard extends StatelessWidget {
  const _WeeklySummaryCard({required this.trend});

  final WeeklyTrend trend;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                const Text(
                  'Ringkasan 7 Hari Terakhir',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                StatusBadge(
                  label: '${trend.summary.loggedDays}/7 hari',
                  tone: BadgeTone.primary,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _MetricTile(
                    label: 'Rata-rata Air',
                    value: '${trend.summary.avgAirMl} ml',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    label: 'Rata-rata Tidur',
                    value: '${trend.summary.avgTidurJam} jam',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: _MetricTile(
                    label: 'Total Olahraga',
                    value: '${trend.summary.totalAktivitasMenit} mnt',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    label: 'Belanja 7 Hari',
                    value: formatRupiah(trend.summary.totalPengeluaran7Hari),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyBarChartCard extends StatelessWidget {
  const _WeeklyBarChartCard({
    required this.days,
    required this.targetAir,
  });

  final List<TrendDay> days;
  final int targetAir;

  @override
  Widget build(BuildContext context) {
    final int maxAir = days.fold<int>(
      math.max(targetAir, 500),
      (int maxVal, TrendDay day) => math.max(maxVal, day.airMl),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Grafik Air Minum & Pengeluaran 7 Hari',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Target harian: $targetAir ml',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            if (days.isEmpty)
              const Text(
                'Belum ada data harian pada rentang 7 hari ini.',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              )
            else
              SizedBox(
                height: 148,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: days.map((TrendDay day) {
                    final double ratio =
                        maxAir > 0 ? (day.airMl / maxAir).clamp(0.0, 1.0) : 0.0;
                    final String shortDay =
                        day.label.split(',').first.trim();

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                day.hasLog ? '${day.airMl}' : '-',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 88,
                              width: double.infinity,
                              alignment: Alignment.bottomCenter,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: FractionallySizedBox(
                                heightFactor: ratio == 0 ? 0.04 : ratio,
                                widthFactor: 1,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: day.hasLog
                                        ? AppColors.primaryAction
                                        : AppColors.border,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              shortDay,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
