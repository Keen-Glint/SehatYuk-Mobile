import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/padang_swap_item.dart';
import '../services/padang_swap_service.dart';

typedef LogSwapAlternativeCallback = Future<void> Function(
  PadangSwapItem item,
);

class PadangSwapScreen extends StatefulWidget {
  const PadangSwapScreen({
    super.key,
    required this.service,
    this.onLogAlternative,
  });

  final PadangSwapService service;
  final LogSwapAlternativeCallback? onLogAlternative;

  @override
  State<PadangSwapScreen> createState() => _PadangSwapScreenState();
}

class _PadangSwapScreenState extends State<PadangSwapScreen> {
  final TextEditingController _searchController = TextEditingController();

  String? _selectedCategory; // null = semua, 'makanan', 'minuman'
  List<PadangSwapItem> _items = const <PadangSwapItem>[];
  bool _isLocalReference = false;
  bool _isLoading = true;
  String? _errorMessage;
  final Set<int> _expandedSwapIds = <int>{};

  @override
  void initState() {
    super.initState();
    _loadSwapMenus();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSwapMenus() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final PadangSwapResponse result = await widget.service.fetchSwapMenus(
        search: _searchController.text,
        kategori: _selectedCategory,
      );
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _isLocalReference = result.isLocalReference;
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

  void _toggleSwap(int id) {
    setState(() {
      if (_expandedSwapIds.contains(id)) {
        _expandedSwapIds.remove(id);
      } else {
        _expandedSwapIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const BrandLogo(subtitle: 'Tukar Menu Padang'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: <Widget>[
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  key: const Key('padang_swap_search_input'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _loadSwapMenus(),
                  decoration: InputDecoration(
                    hintText: 'Cari Teh Talua, Rendang, Es Tebak...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      tooltip: 'Cari kuliner Padang',
                      onPressed: _loadSwapMenus,
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <(String?, String)>[
                    (null, 'Semua'),
                    ('makanan', 'Makanan'),
                    ('minuman', 'Minuman'),
                  ].map(((String?, String) opt) {
                    final bool selected = _selectedCategory == opt.$1;
                    return InkWell(
                      onTap: () {
                        setState(() => _selectedCategory = opt.$1);
                        _loadSwapMenus();
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primarySoft
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          opt.$2,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const LoadingStateView(message: 'Memuat kuliner khas Padang...');
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _loadSwapMenus,
      );
    }

    if (_items.isEmpty) {
      return EmptyStateView(
        icon: Icons.swap_horiz_rounded,
        title: 'Kuliner Tidak Ditemukan',
        description:
            'Coba kata kunci lain seperti Teh Talua, Rendang, atau Bubur Kampiun.',
        actionLabel: 'Reset Pencarian',
        onAction: () {
          _searchController.clear();
          setState(() => _selectedCategory = null);
          _loadSwapMenus();
        },
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSwapMenus,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (_isLocalReference)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: StatusBadge(
                  label: 'Referensi TKPI Padang (Siap Sinkron API v4.0)',
                  tone: BadgeTone.neutral,
                ),
              ),
            ),
          ..._items.map(
            (PadangSwapItem item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _PadangSwapCard(
                item: item,
                isExpanded: _expandedSwapIds.contains(item.id),
                onToggleSwap: () => _toggleSwap(item.id),
                onLogAlternative: widget.onLogAlternative == null
                    ? null
                    : () async {
                        await widget.onLogAlternative!(item);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '"${item.alternatifSehat.namaMenu}" dicatat ke Log Makan.',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PadangSwapCard extends StatelessWidget {
  const _PadangSwapCard({
    required this.item,
    required this.isExpanded,
    required this.onToggleSwap,
    this.onLogAlternative,
  });

  final PadangSwapItem item;
  final bool isExpanded;
  final VoidCallback onToggleSwap;
  final VoidCallback? onLogAlternative;

  @override
  Widget build(BuildContext context) {
    final BadgeTone gradeTone = switch (item.sugarGrade.toUpperCase()) {
      'A' => BadgeTone.emerald,
      'B' => BadgeTone.primary,
      'C' => BadgeTone.amber,
      _ => BadgeTone.rose,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                StatusBadge(
                  label: item.kategori == 'minuman' ? 'Minuman' : 'Makanan',
                  tone: BadgeTone.neutral,
                ),
                StatusBadge(
                  label: 'Grade ${item.sugarGrade.toUpperCase()}',
                  tone: gradeTone,
                  showDot: true,
                ),
                StatusBadge(
                  label: '${item.kaloriKkal} kkal',
                  tone: BadgeTone.primary,
                ),
                StatusBadge(
                  label:
                      'Gula ${item.gulaGram.toStringAsFixed(0)} g (${item.gulaSdt} sdt)',
                  tone: gradeTone,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.namaKuliner,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.amberBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.amberBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.directions_run_rounded,
                    size: 18,
                    color: AppColors.amberText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.setaraOlahraga.konteksLokal,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.amberText,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: Key('swap_toggle_${item.id}'),
                onPressed: onToggleSwap,
                icon: Icon(
                  isExpanded
                      ? Icons.expand_less_rounded
                      : Icons.swap_horiz_rounded,
                  size: 18,
                ),
                label: Text(
                  isExpanded
                      ? 'Sembunyikan Alternatif'
                      : 'Tukar Versi Lebih Sehat',
                ),
              ),
            ),
            if (isExpanded) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.emeraldBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.emeraldBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const StatusBadge(
                      label: 'Alternatif Lebih Sehat',
                      tone: BadgeTone.emerald,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.alternatifSehat.namaMenu,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emeraldText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        StatusBadge(
                          label:
                              'Hemat ${item.alternatifSehat.hematKalori} kkal',
                          tone: BadgeTone.emerald,
                        ),
                        StatusBadge(
                          label:
                              'Hemat ${item.alternatifSehat.hematGulaGram.toStringAsFixed(1)} g gula (${item.alternatifSehat.hematGulaSdt} sdt)',
                          tone: BadgeTone.emerald,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tips: ${item.alternatifSehat.tipsPesan}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.emeraldText,
                        height: 1.4,
                      ),
                    ),
                    if (onLogAlternative != null) ...<Widget>[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          key: Key('log_swap_${item.id}'),
                          onPressed: onLogAlternative,
                          icon: const Icon(Icons.add_task_rounded, size: 18),
                          label: const Text('Catat Alternatif Ini ke Log'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Sumber: ${item.sumberGizi}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
