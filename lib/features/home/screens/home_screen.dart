import 'package:flutter/material.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../compare/models/menu_item.dart';
import '../../compare/widgets/menu_detail_sheet.dart';
import '../../habits/models/article_item.dart';
import '../../habits/widgets/article_detail_sheet.dart';
import '../models/home_summary.dart';
import '../services/home_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.homeService,
    required this.onNavigateTab,
    this.onLogMenu,
  });

  final HomeService homeService;
  final ValueChanged<int> onNavigateTab;
  final Future<void> Function(MenuItem menu)? onLogMenu;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeSummary? _summary;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final HomeSummary data = await widget.homeService.fetchHomeSummary();
      if (!mounted) return;
      setState(() {
        _summary = data;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _summary == null) {
      return const LoadingStateView(message: 'Memuat ringkasan SehatYuk...');
    }

    if (_errorMessage != null && _summary == null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadSummary,
      );
    }

    final HomeSummary? summary = _summary;
    if (summary == null) {
      return EmptyStateView(
        title: 'Ringkasan Belum Tersedia',
        description: 'Belum ada data menu atau artikel dari server.',
        actionLabel: 'Muat Ulang',
        onAction: _loadSummary,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSummary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _buildHeroCard(summary.stats),
          const SizedBox(height: 16),
          _buildStatsGrid(summary.stats),
          const SizedBox(height: 20),
          const Text(
            'Status Anggaran Harian',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          _BudgetStatusTile(
            label: 'Aman',
            range: '≥ ${formatRupiah(summary.stats.batasTanggalTua)}',
            description:
                'Rekomendasi 3-tier tampil lengkap mulai dari Siap Masak, Beli Tambahan Ringan, hingga opsi Warteg.',
            tone: BadgeTone.emerald,
          ),
          const SizedBox(height: 10),
          _BudgetStatusTile(
            label: 'Mode Tanggal Tua',
            range: 'Rp0 – ${formatRupiah(summary.stats.batasTanggalTua - 1)}',
            description:
                'Aktif otomatis menyorot menu stok Rp0 dan pilihan warteg ramah kantong di bawah ${formatRupiah(summary.stats.batasTanggalTua)} secara suportif.',
            tone: BadgeTone.amber,
          ),
          const SizedBox(height: 10),
          const _BudgetStatusTile(
            label: 'Melewati Anggaran',
            range: '< Rp0',
            description:
                'Menampilkan selisih secara transparan tanpa memaksa angka jadi nol serta memprioritaskan olahan stok Rp0.',
            tone: BadgeTone.rose,
          ),
          const SizedBox(height: 22),
          _SectionHeader(
            title: 'Cuplikan Menu 3-Tier',
            actionLabel: 'Lihat Semua',
            onAction: () => widget.onNavigateTab(3),
          ),
          const SizedBox(height: 10),
          if (summary.featuredMenus.isEmpty)
            const EmptyStateView(
              title: 'Belum Ada Cuplikan Menu',
              description: 'Katalog menu aktif belum tersedia di database.',
            )
          else
            ...summary.featuredMenus.map(
              (MenuItem menu) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _FeaturedMenuCard(
                  menu: menu,
                  onTap: () => showMenuDetailSheet(
                    context,
                    menu,
                    onLogMenu: widget.onLogMenu,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          _SectionHeader(
            title: 'Artikel Edukasi Terbaru',
            actionLabel: 'Buka Artikel',
            onAction: () => widget.onNavigateTab(4),
          ),
          const SizedBox(height: 10),
          if (summary.latestArticles.isEmpty)
            const EmptyStateView(
              title: 'Belum Ada Artikel Terbit',
              description: 'Artikel edukasi kesehatan akan tampil di sini.',
            )
          else
            ...summary.latestArticles.map(
              (ArticleItem article) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _LatestArticleCard(
                  article: article,
                  onTap: () => showArticleDetailSheet(context, article),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(HomeStats stats) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const StatusBadge(
              label: 'Hemat & Sehat Anak Kos',
              tone: BadgeTone.amber,
              showDot: true,
            ),
            const SizedBox(height: 12),
            const Text(
              'Masak dari Stok & Alat Dulu, Baru Beli Sesuai Sisa Budget',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tersedia ${stats.totalMenuAktif} menu terkurasi dan ${stats.totalArtikelTerbit} artikel edukasi bersumber resmi untuk menjaga pola makan hemat dan teratur.',
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => widget.onNavigateTab(1),
                    child: const Text('Cek Stok & Alat'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => widget.onNavigateTab(3),
                    child: const Text('Masak vs Beli'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid(HomeStats stats) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _StatPill(
            label: 'Menu Masak',
            value: '${stats.totalMenuMasak}',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatPill(
            label: 'Opsi Warteg',
            value: '${stats.totalMenuWarteg}',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatPill(
            label: 'Artikel',
            value: '${stats.totalArtikelTerbit}',
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(actionLabel),
        ),
      ],
    );
  }
}

class _FeaturedMenuCard extends StatelessWidget {
  const _FeaturedMenuCard({
    required this.menu,
    required this.onTap,
  });

  final MenuItem menu;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  StatusBadge(
                    label: menu.isWarteg ? 'Warteg / Beli' : 'Masak Kos',
                    tone: menu.isWarteg ? BadgeTone.amber : BadgeTone.primary,
                  ),
                  const Spacer(),
                  Text(
                    menu.estimasiHarga == 0
                        ? 'Rp0 (Stok)'
                        : formatRupiah(menu.estimasiHarga),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: menu.estimasiHarga == 0
                          ? AppColors.emeraldText
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                menu.namaMenu,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                menu.deskripsi,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              if (menu.alatMasak.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: menu.alatMasak
                      .take(3)
                      .map(
                        (String slug) => StatusBadge(
                          label: MasterSlugs.labelFor(slug),
                          tone: BadgeTone.neutral,
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LatestArticleCard extends StatelessWidget {
  const _LatestArticleCard({
    required this.article,
    required this.onTap,
  });

  final ArticleItem article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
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
    );
  }
}

class _BudgetStatusTile extends StatelessWidget {
  const _BudgetStatusTile({
    required this.label,
    required this.range,
    required this.description,
    required this.tone,
  });

  final String label;
  final String range;
  final String description;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, Color titleColor) = switch (tone) {
      BadgeTone.emerald => (
          AppColors.emeraldBg,
          AppColors.emeraldBorder,
          AppColors.emeraldText,
        ),
      BadgeTone.amber => (
          AppColors.amberBg,
          AppColors.amberBorder,
          AppColors.amberText,
        ),
      BadgeTone.rose => (
          AppColors.roseBg,
          AppColors.roseBorder,
          AppColors.roseText,
        ),
      _ => (AppColors.surface, AppColors.border, AppColors.textPrimary),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              StatusBadge(label: label, tone: tone),
              const Spacer(),
              Text(
                range,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: TextStyle(
              fontSize: 13,
              color: titleColor,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
