import 'package:flutter/material.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/nutrition_utils.dart';
import '../../../core/widgets/app_motion.dart';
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
    this.onOpenSnapMeal,
    this.onOpenPadangSwap,
    this.onOpenSugarLabel,
    this.onOpenMealPlan,
  });

  final HomeService homeService;
  final ValueChanged<int> onNavigateTab;
  final Future<void> Function(MenuItem menu)? onLogMenu;
  final VoidCallback? onOpenSnapMeal;
  final VoidCallback? onOpenPadangSwap;
  final VoidCallback? onOpenSugarLabel;
  final VoidCallback? onOpenMealPlan;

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
          StaggeredFadeSlide(index: 0, child: _buildHeroCard()),
          const SizedBox(height: 14),
          if (widget.onOpenSnapMeal != null) ...<Widget>[
            StaggeredFadeSlide(index: 1, child: _buildSnapMealBanner()),
            const SizedBox(height: 10),
          ],
          if (widget.onOpenPadangSwap != null ||
              widget.onOpenSugarLabel != null) ...<Widget>[
            StaggeredFadeSlide(index: 2, child: _buildPadangQuickActions()),
            const SizedBox(height: 10),
          ],
          if (widget.onOpenMealPlan != null) ...<Widget>[
            StaggeredFadeSlide(index: 3, child: _buildMealPlanBanner()),
            const SizedBox(height: 14),
          ],
          StaggeredFadeSlide(index: 4, child: _buildStatsGrid(summary.stats)),
          const SizedBox(height: 16),
          _buildCompactBudgetGuideCard(summary.stats.batasTanggalTua),
          const SizedBox(height: 20),
          _SectionHeader(
            title: 'Pilihan Menu Sehat',
            actionLabel: 'Lihat Semua',
            onAction: () => widget.onNavigateTab(3),
          ),
          const SizedBox(height: 8),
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
          const SizedBox(height: 12),
          _SectionHeader(
            title: 'Artikel Edukasi',
            actionLabel: 'Semua Artikel',
            onAction: () => widget.onNavigateTab(4),
          ),
          const SizedBox(height: 8),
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

  Widget _buildHeroCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const StatusBadge(
              label: 'SehatYuk Padang • Berbasis TKPI',
              tone: BadgeTone.primary,
              showDot: true,
            ),
            const SizedBox(height: 10),
            const Text(
              'Diet Sehat & Kontrol Gula Tanpa Anti Kuliner Padang',
              style: TextStyle(
                fontSize: 18.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pilih menu dari stok rumah atau opsi cerdas Ampera Padang sesuai target kalori, batas gula, dan budget.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => widget.onNavigateTab(1),
                    child: const Text(
                      'Cek Stok & Alat',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => widget.onNavigateTab(3),
                    child: const Text(
                      'Masak vs Beli',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSnapMealBanner() {
    return PressableScale(
      child: Material(
        color: AppColors.primarySoft,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const Key('home_snap_meal_button'),
        borderRadius: BorderRadius.circular(14),
        onTap: widget.onOpenSnapMeal,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.primaryBorder),
          ),
          child: const Row(
            children: <Widget>[
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary,
                child: Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Snap & Cek Gizi (Foto Piring)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Foto makanan atau label kemasan • Cek kalori, gula & Isi Piringku',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildMealPlanBanner() {
    return PressableScale(
      child: Material(
        color: AppColors.emeraldBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const Key('home_meal_plan_button'),
        borderRadius: BorderRadius.circular(14),
        onTap: widget.onOpenMealPlan,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.emeraldBorder),
          ),
          child: const Row(
            children: <Widget>[
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.emeraldText,
                child: Icon(
                  Icons.calendar_month_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Auto Meal Plan Harian',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Susun paket Pagi–Malam + ganti menu per slot sesuai target',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.emeraldText,
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildPadangQuickActions() {
    return Row(
      children: <Widget>[
        if (widget.onOpenPadangSwap != null)
          Expanded(
            child: PressableScale(
              child: _QuickFeatureCard(
                key: const Key('home_padang_swap_button'),
                icon: Icons.swap_horiz_rounded,
                title: 'Tukar Menu Padang',
                subtitle: 'Setara GOR & Pantai',
                tone: BadgeTone.amber,
                onTap: widget.onOpenPadangSwap!,
              ),
            ),
          ),
        if (widget.onOpenPadangSwap != null && widget.onOpenSugarLabel != null)
          const SizedBox(width: 10),
        if (widget.onOpenSugarLabel != null)
          Expanded(
            child: PressableScale(
              child: _QuickFeatureCard(
                key: const Key('home_sugar_label_button'),
                icon: Icons.qr_code_scanner_rounded,
                title: 'Cek Label Gula',
                subtitle: 'Grade A–D Kemasan',
                tone: BadgeTone.primary,
                onTap: widget.onOpenSugarLabel!,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatsGrid(HomeStats stats) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _StatPill(
            label: 'Masak Sendiri',
            value: '${stats.totalMenuMasak}',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatPill(
            label: 'Beli Sehat',
            value: '${stats.totalMenuWarteg}',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatPill(
            label: 'Artikel',
            value: '${stats.totalArtikelTerbit}',
          ),
        ),
      ],
    );
  }

  Widget _buildCompactBudgetGuideCard(int threshold) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Panduan Status Anggaran',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            _BudgetGuideRow(
              label: 'Aman',
              range: '≥ ${formatRupiah(threshold)}',
              note: 'Semua opsi masak & beli tampil lengkap',
              tone: BadgeTone.emerald,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(height: 1),
            ),
            _BudgetGuideRow(
              label: 'Mode Tanggal Tua',
              range: 'Rp0 – ${formatRupiah(threshold - 1)}',
              note: 'Prioritas olahan stok Rp0 & menu hemat',
              tone: BadgeTone.amber,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(height: 1),
            ),
            const _BudgetGuideRow(
              label: 'Melewati Anggaran',
              range: '< Rp0',
              note: 'Selisih tampil jujur, utamakan stok Rp0',
              tone: BadgeTone.rose,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickFeatureCard extends StatelessWidget {
  const _QuickFeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tone,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final BadgeTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color iconColor) = switch (tone) {
      BadgeTone.amber => (AppColors.amberBg, AppColors.amberText),
      _ => (AppColors.primarySoft, AppColors.primary),
    };

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetGuideRow extends StatelessWidget {
  const _BudgetGuideRow({
    required this.label,
    required this.range,
    required this.note,
    required this.tone,
  });

  final String label;
  final String range;
  final String note;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            StatusBadge(label: label, tone: tone),
            Text(
              range,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          note,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15.5,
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
    final String? sugarLevel = menu.resolvedSugarLevel;
    final BadgeTone sugarTone = switch (sugarLevel) {
      'rendah' => BadgeTone.emerald,
      'sedang' => BadgeTone.amber,
      'tinggi' => BadgeTone.rose,
      _ => BadgeTone.neutral,
    };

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
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: StatusBadge(
                        label: menu.isWarteg ? 'Beli Sehat' : 'Masak Sendiri',
                        tone: menu.isWarteg
                            ? BadgeTone.amber
                            : BadgeTone.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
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
              const SizedBox(height: 8),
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
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  if (menu.kaloriKkal != null)
                    StatusBadge(
                      label: '${menu.kaloriKkal} kkal',
                      tone: BadgeTone.neutral,
                    ),
                  if (menu.gulaGram != null)
                    StatusBadge(
                      label:
                          'Gula ${NutritionCalculator.formatSugarWithTeaspoons(menu.gulaGram!)}',
                      tone: sugarTone,
                      showDot: true,
                    ),
                  if (!menu.hasNutritionData)
                    ...menu.alatMasak.take(2).map(
                          (String slug) => StatusBadge(
                            label: MasterSlugs.labelFor(slug),
                            tone: BadgeTone.neutral,
                          ),
                        ),
                ],
              ),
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
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sumber: ${article.sumber}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
