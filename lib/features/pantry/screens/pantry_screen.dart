import 'package:flutter/material.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../compare/models/menu_item.dart';
import '../../compare/widgets/menu_detail_sheet.dart';
import '../models/recommendation_result.dart';
import '../services/pantry_service.dart';

class PantryScreen extends StatefulWidget {
  const PantryScreen({
    super.key,
    required this.pantryService,
    this.onLogMenu,
  });

  final PantryService pantryService;
  final Future<void> Function(MenuItem menu)? onLogMenu;

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  final TextEditingController _budgetController =
      TextEditingController(text: '25000');

  Set<String> _selectedTools = <String>{'rice_cooker'};
  Set<String> _selectedIngredients = <String>{'beras_putih', 'telur'};
  int _sisaAnggaran = 25000;
  String? _budgetError;

  RecommendationResult? _result;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initAndFetch();
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _initAndFetch() async {
    final SavedPantryState saved =
        await widget.pantryService.loadLocalSelection();
    if (!mounted) return;

    setState(() {
      _selectedTools = saved.alatMasak.toSet();
      _selectedIngredients = saved.bahanTersedia.toSet();
      _sisaAnggaran = saved.sisaAnggaran;
      _budgetController.text = '${saved.sisaAnggaran}';
    });

    await _evaluateRecommendations();
  }

  void _toggleTool(String slug) {
    setState(() {
      if (slug == 'tanpa_alat') {
        _selectedTools = _selectedTools.contains('tanpa_alat')
            ? <String>{}
            : <String>{'tanpa_alat'};
      } else {
        final Set<String> next = Set<String>.from(_selectedTools)
          ..remove('tanpa_alat');
        if (next.contains(slug)) {
          next.remove(slug);
        } else {
          next.add(slug);
        }
        _selectedTools = next;
      }
    });
  }

  void _toggleIngredient(String slug) {
    setState(() {
      final Set<String> next = Set<String>.from(_selectedIngredients);
      if (next.contains(slug)) {
        next.remove(slug);
      } else {
        next.add(slug);
      }
      _selectedIngredients = next;
    });
  }

  void _applyBudgetPreset(int amount) {
    setState(() {
      _sisaAnggaran = amount;
      _budgetController.text = '$amount';
      _budgetError = null;
    });
    _evaluateRecommendations();
  }

  Future<void> _evaluateRecommendations() async {
    final int? parsedBudget = int.tryParse(_budgetController.text.trim());
    if (parsedBudget == null) {
      setState(() {
        _budgetError =
            'Masukkan nominal angka yang valid (boleh negatif jika over budget).';
      });
      return;
    }

    setState(() {
      _sisaAnggaran = parsedBudget;
      _budgetError = null;
      _isLoading = true;
      _errorMessage = null;
    });

    final List<String> toolsList = _selectedTools.toList(growable: false);
    final List<String> ingredientsList =
        _selectedIngredients.toList(growable: false);

    await widget.pantryService.saveLocalSelection(
      alatMasak: toolsList,
      bahanTersedia: ingredientsList,
      sisaAnggaran: parsedBudget,
    );

    try {
      final RecommendationResult data =
          await widget.pantryService.previewRecommendations(
        alatMasak: toolsList,
        bahanTersedia: ingredientsList,
        sisaAnggaran: parsedBudget,
      );
      if (!mounted) return;
      setState(() {
        _result = data;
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
    return RefreshIndicator(
      onRefresh: _evaluateRecommendations,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _buildSelectionCard(),
          const SizedBox(height: 16),
          _buildResultsSection(),
        ],
      ),
    );
  }

  Widget _buildSelectionCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Cari Menu Sesuai Stok & Budget',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pilih alat dan bahan yang tersedia untuk melihat menu 3-Tier.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              '1. Alat Masak',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MasterSlugs.alatMasak
                  .map(
                    (SlugOption option) => _SlugChip(
                      key: Key('tool_chip_${option.slug}'),
                      label: option.label,
                      selected: _selectedTools.contains(option.slug),
                      isHighlightDanger: option.slug == 'tanpa_alat',
                      onTap: () => _toggleTool(option.slug),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '2. Bahan di Rumah (${_selectedIngredients.length} dipilih)',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (_selectedIngredients.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() => _selectedIngredients = <String>{});
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(44, 36),
                    ),
                    child: const Text('Reset'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MasterSlugs.bahanUtama
                  .map(
                    (SlugOption option) => _SlugChip(
                      key: Key('ingredient_chip_${option.slug}'),
                      label: option.label,
                      selected: _selectedIngredients.contains(option.slug),
                      onTap: () => _toggleIngredient(option.slug),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 16),
            const Text(
              '3. Sisa Anggaran Hari Ini',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('pantry_budget_input'),
              controller: _budgetController,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: InputDecoration(
                labelText: 'Nominal Rupiah',
                hintText: 'Contoh: 25000',
                errorText: _budgetError,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <(int, String)>[
                (30000, 'Rp30.000'),
                (15000, 'Rp15.000'),
                (10000, 'Rp10.000'),
                (0, 'Rp0'),
                (-5000, '-Rp5.000'),
              ]
                  .map(
                    ((int, String) preset) => _SlugChip(
                      key: Key('budget_preset_${preset.$1}'),
                      label: preset.$2,
                      selected: _sisaAnggaran == preset.$1,
                      isHighlightDanger: preset.$1 < 0,
                      onTap: () => _applyBudgetPreset(preset.$1),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('evaluate_3tier_button'),
                onPressed: _isLoading ? null : _evaluateRecommendations,
                icon: const Icon(Icons.search_rounded, size: 18),
                label: Text(
                  _isLoading
                      ? 'Menyusun Menu...'
                      : 'Lihat Rekomendasi Menu',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsSection() {
    if (_isLoading) {
      return const Card(
        child: LoadingStateView(message: 'Menyusun rekomendasi 3-Tier...'),
      );
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _evaluateRecommendations,
      );
    }

    final RecommendationResult? result = _result;
    if (result == null) {
      return EmptyStateView(
        title: 'Belum Ada Hasil Rekomendasi',
        description:
            'Pilih alat masak dan bahan tersedia lalu tekan Lihat Rekomendasi Menu.',
        actionLabel: 'Cek Sekarang',
        onAction: _evaluateRecommendations,
      );
    }

    final (BadgeTone statusTone, String statusLabel) =
        switch (result.budgetStatus) {
      'over_budget' => (BadgeTone.rose, 'Melewati Anggaran'),
      'survival_mode' => (BadgeTone.amber, 'Mode Tanggal Tua'),
      _ => (BadgeTone.emerald, 'Anggaran Aman'),
    };

    final List<Widget> tierSections = _buildOrderedTierSections(result);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _ReadinessCard(
          result: result,
          statusTone: statusTone,
          statusLabel: statusLabel,
        ),
        const SizedBox(height: 14),
        if (result.totalCount == 0)
          const EmptyStateView(
            title: 'Belum Ada Menu yang Cocok',
            description:
                'Coba tambah pilihan bahan/alat atau sesuaikan anggaran.',
          )
        else
          ...tierSections,
      ],
    );
  }

  List<Widget> _buildOrderedTierSections(RecommendationResult result) {
    final List<
        ({
          String id,
          String title,
          String subtitle,
          BadgeTone tone,
          List<MenuItem> items,
        })> allTiers = <({
      String id,
      String title,
      String subtitle,
      BadgeTone tone,
      List<MenuItem> items,
    })>[
      (
        id: 'tier_1',
        title: 'Tier 1 • Siap Masak',
        subtitle: 'Bahan & alat sudah lengkap di rumah.',
        tone: BadgeTone.emerald,
        items: result.tier1SiapMasak,
      ),
      (
        id: 'tier_2',
        title: 'Tier 2 • Tambah Bahan Sedikit',
        subtitle: 'Sebagian bahan sudah ada, cukup beli sisanya.',
        tone: BadgeTone.primary,
        items: result.tier2BeliTambahan,
      ),
      (
        id: 'tier_3',
        title: 'Tier 3 • Beli Makanan Sehat',
        subtitle: 'Pilihan praktis siap santap sesuai sisa anggaran.',
        tone: BadgeTone.amber,
        items: result.tier3TerpaksaBeli,
      ),
    ];

    allTiers.sort((a, b) {
      if (a.id == result.primaryTier && b.id != result.primaryTier) return -1;
      if (b.id == result.primaryTier && a.id != result.primaryTier) return 1;
      return 0;
    });

    return allTiers
        .map(
          (tier) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _TierGroupCard(
              title: tier.title,
              subtitle: tier.subtitle,
              tone: tier.tone,
              isPrimary: tier.id == result.primaryTier,
              menus: tier.items,
              onMenuTap: (MenuItem menu) => showMenuDetailSheet(
                context,
                menu,
                onLogMenu: widget.onLogMenu,
              ),
            ),
          ),
        )
        .toList(growable: false);
  }
}

class _SlugChip extends StatelessWidget {
  const _SlugChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.isHighlightDanger = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isHighlightDanger;

  @override
  Widget build(BuildContext context) {
    final Color activeBg =
        isHighlightDanger ? AppColors.roseBg : AppColors.primarySoft;
    final Color activeBorder =
        isHighlightDanger ? AppColors.roseBorder : AppColors.primary;
    final Color activeText =
        isHighlightDanger ? AppColors.roseText : AppColors.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? activeBg : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? activeBorder : AppColors.inputBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (selected) ...<Widget>[
              Icon(Icons.check_rounded, size: 15, color: activeText),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? activeText : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadinessCard extends StatelessWidget {
  const _ReadinessCard({
    required this.result,
    required this.statusTone,
    required this.statusLabel,
  });

  final RecommendationResult result;
  final BadgeTone statusTone;
  final String statusLabel;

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
                StatusBadge(label: statusLabel, tone: statusTone),
                Text(
                  'Sisa: ${formatRupiah(result.sisaAnggaran)}',
                  key: const Key('pantry_remaining_budget'),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: result.sisaAnggaran < 0
                        ? AppColors.roseText
                        : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              result.readiness.headline,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              result.readiness.description,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TierGroupCard extends StatelessWidget {
  const _TierGroupCard({
    required this.title,
    required this.subtitle,
    required this.tone,
    required this.isPrimary,
    required this.menus,
    required this.onMenuTap,
  });

  final String title;
  final String subtitle;
  final BadgeTone tone;
  final bool isPrimary;
  final List<MenuItem> menus;
  final ValueChanged<MenuItem> onMenuTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isPrimary ? AppColors.primary : AppColors.border,
          width: isPrimary ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (isPrimary)
                  const StatusBadge(
                    label: 'Utama',
                    tone: BadgeTone.primary,
                  )
                else
                  StatusBadge(
                    label: '${menus.length} menu',
                    tone: tone,
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            if (menus.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'Belum ada menu pada tier ini untuk pilihan saat ini.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                ),
              )
            else
              ...menus.take(10).map(
                (MenuItem menu) {
                  final String? sugarLevel = menu.resolvedSugarLevel;
                  final BadgeTone sugarTone = switch (sugarLevel) {
                    'rendah' => BadgeTone.emerald,
                    'sedang' => BadgeTone.amber,
                    'tinggi' => BadgeTone.rose,
                    _ => BadgeTone.neutral,
                  };

                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: InkWell(
                      onTap: () => onMenuTap(menu),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    menu.namaMenu,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  menu.estimasiHarga == 0
                                      ? 'Rp0'
                                      : formatRupiah(menu.estimasiHarga),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: menu.estimasiHarga == 0
                                        ? AppColors.emeraldText
                                        : AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              menu.deskripsi,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (menu.hasNutritionData ||
                                menu.bahanKurang.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 8),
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
                                      label: 'Gula ${menu.gulaGram} g',
                                      tone: sugarTone,
                                      showDot: true,
                                    ),
                                  ...menu.bahanKurang.map(
                                    (String slug) => StatusBadge(
                                      label:
                                          'Kurang: ${MasterSlugs.labelFor(slug)}',
                                      tone: BadgeTone.amber,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
