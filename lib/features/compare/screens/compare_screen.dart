import 'package:flutter/material.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/nutrition_utils.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/menu_item.dart';
import '../services/menu_service.dart';
import '../widgets/menu_detail_sheet.dart';

class CompareScreen extends StatefulWidget {
  const CompareScreen({
    super.key,
    required this.menuService,
    this.onLogMenu,
  });

  final MenuService menuService;
  final Future<void> Function(MenuItem menu)? onLogMenu;

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  final TextEditingController _searchController = TextEditingController();

  String? _selectedCategory; // null = semua, 'masak', 'warteg'
  String? _selectedTool;
  List<MenuItem> _menus = const <MenuItem>[];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadMenus();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMenus() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final List<MenuItem> items = await widget.menuService.fetchMenus(
        search: _searchController.text,
        kategori: _selectedCategory,
        alatMasak: _selectedTool,
      );
      if (!mounted) return;
      setState(() {
        _menus = items;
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

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _selectedCategory = null;
      _selectedTool = null;
    });
    _loadMenus();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TextField(
                key: const Key('compare_search_input'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _loadMenus(),
                decoration: InputDecoration(
                  hintText: 'Cari menu sehat atau minuman...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    tooltip: 'Cari menu',
                    onPressed: _loadMenus,
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    _FilterChipButton(
                      label: 'Semua',
                      selected: _selectedCategory == null,
                      onTap: () {
                        setState(() => _selectedCategory = null);
                        _loadMenus();
                      },
                    ),
                    const SizedBox(width: 8),
                    _FilterChipButton(
                      label: 'Masak Sendiri',
                      selected: _selectedCategory == 'masak',
                      onTap: () {
                        setState(() => _selectedCategory = 'masak');
                        _loadMenus();
                      },
                    ),
                    const SizedBox(width: 8),
                    _FilterChipButton(
                      label: 'Beli Sehat',
                      selected: _selectedCategory == 'warteg',
                      onTap: () {
                        setState(() => _selectedCategory = 'warteg');
                        _loadMenus();
                      },
                    ),
                    const SizedBox(width: 12),
                    ...MasterSlugs.alatMasak
                        .where((SlugOption item) => item.slug != 'tanpa_alat')
                        .map(
                          (SlugOption item) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _FilterChipButton(
                              label: item.label,
                              selected: _selectedTool == item.slug,
                              onTap: () {
                                setState(() {
                                  _selectedTool = _selectedTool == item.slug
                                      ? null
                                      : item.slug;
                                });
                                _loadMenus();
                              },
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const LoadingStateView(message: 'Memuat katalog menu...');
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadMenus,
      );
    }

    if (_menus.isEmpty) {
      return EmptyStateView(
        icon: Icons.restaurant_menu_outlined,
        title: 'Menu Tidak Ditemukan',
        description:
            'Tidak ada menu yang sesuai dengan pencarian atau filter saat ini.',
        actionLabel: 'Reset Filter',
        onAction: _resetFilters,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadMenus,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _menus.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (BuildContext context, int index) {
          final MenuItem menu = _menus[index];
          final String? sugarLevel = menu.resolvedSugarLevel;
          final BadgeTone sugarTone = switch (sugarLevel) {
            'rendah' => BadgeTone.emerald,
            'sedang' => BadgeTone.amber,
            'tinggi' => BadgeTone.rose,
            _ => BadgeTone.neutral,
          };

          return Card(
            child: InkWell(
              onTap: () => showMenuDetailSheet(
                context,
                menu,
                onLogMenu: widget.onLogMenu,
              ),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: <Widget>[
                              StatusBadge(
                                label: menu.isWarteg
                                    ? 'Beli Sehat'
                                    : 'Masak Sendiri',
                                tone: menu.isWarteg
                                    ? BadgeTone.amber
                                    : BadgeTone.primary,
                              ),
                              if (sugarLevel != null)
                                StatusBadge(
                                  label: NutritionCalculator.sugarLevelLabel(
                                    sugarLevel,
                                  ),
                                  tone: sugarTone,
                                  showDot: true,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          menu.estimasiHarga == 0
                              ? 'Rp0'
                              : formatRupiah(menu.estimasiHarga),
                          style: TextStyle(
                            fontSize: 13.5,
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
                          ),
                        if (menu.proteinGram != null)
                          StatusBadge(
                            label:
                                'Protein ${menu.proteinGram!.toStringAsFixed(0)} g',
                            tone: BadgeTone.neutral,
                          ),
                        ...menu.alatMasak
                            .where((String s) => s != 'tanpa_alat')
                            .take(2)
                            .map(
                              (String slug) => StatusBadge(
                                label: MasterSlugs.labelFor(slug),
                                tone: BadgeTone.primary,
                              ),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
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
          color: selected ? AppColors.primarySoft : AppColors.background,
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
