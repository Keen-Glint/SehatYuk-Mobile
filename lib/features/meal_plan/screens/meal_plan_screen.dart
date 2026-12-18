import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_motion.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/meal_plan.dart';
import '../services/meal_plan_service.dart';

typedef LogMealPlanSlotCallback = Future<void> Function(
  String slot,
  MealPlanSlotItem item,
);

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({
    super.key,
    required this.service,
    this.defaultBudgetHarian = 40000,
    this.targetKaloriHarian = 1800,
    this.batasGulaGram = 25,
    this.onLogSlot,
  });

  final MealPlanService service;
  final int defaultBudgetHarian;
  final int targetKaloriHarian;
  final int batasGulaGram;
  final LogMealPlanSlotCallback? onLogSlot;

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  late final TextEditingController _budgetController;

  MealPlanResult? _result;
  bool _isLoadingAll = false;
  String? _shufflingSlot;
  String? _loggingSlot;
  String? _errorMessage;
  bool _canOfferDemoPreview = false;

  final Map<String, Set<int>> _excludedIdsBySlot = <String, Set<int>>{};

  static const List<int> _budgetPresets = <int>[25000, 40000, 60000];

  @override
  void initState() {
    super.initState();
    _budgetController = TextEditingController(
      text: '${widget.defaultBudgetHarian}',
    );
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  int _parseBudget() {
    final String cleaned = _budgetController.text.replaceAll(RegExp(r'[^0-9-]'), '');
    return int.tryParse(cleaned) ?? widget.defaultBudgetHarian;
  }

  Future<void> _generateAll() async {
    final int budget = _parseBudget();
    if (budget < 0) {
      setState(() {
        _errorMessage = 'Budget harian tidak boleh negatif.';
        _canOfferDemoPreview = false;
      });
      return;
    }

    setState(() {
      _isLoadingAll = true;
      _errorMessage = null;
      _canOfferDemoPreview = false;
      _excludedIdsBySlot.clear();
    });

    try {
      final MealPlanResult generated = await widget.service.generate(
        slot: 'all',
        excludeMenuIds: const <int>[],
        budgetHarian: budget,
      );
      if (!mounted) return;
      setState(() {
        _result = generated;
        _isLoadingAll = false;
      });
    } on MealPlanValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoadingAll = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      final bool isEndpointNotReady =
          error.statusCode == 404 || error.statusCode == null;
      setState(() {
        _errorMessage = isEndpointNotReady
            ? 'Endpoint Auto Meal Plan (/api/v1/meal-plan/generate) belum terjangkau di server. Pastikan backend v4.0 aktif lalu coba lagi.'
            : error.message;
        _canOfferDemoPreview = isEndpointNotReady;
        _isLoadingAll = false;
      });
    }
  }

  void _loadDemoPreview() {
    final int budget = _parseBudget() < 0 ? 40000 : _parseBudget();
    setState(() {
      _excludedIdsBySlot.clear();
      _result = MealPlanService.generateDemoPreview(
        kaloriHarian: widget.targetKaloriHarian,
        batasGulaGram: widget.batasGulaGram,
        budgetHarian: budget,
      );
      _errorMessage = null;
      _canOfferDemoPreview = false;
    });
  }

  Future<void> _shuffleSlot(String slot) async {
    final MealPlanResult? current = _result;
    if (current == null || _shufflingSlot != null || _isLoadingAll) return;

    final MealPlanSlotItem? existingItem = current.plan[slot];
    final Set<int> excluded = _excludedIdsBySlot.putIfAbsent(
      slot,
      () => <int>{},
    );
    if (existingItem != null && existingItem.id > 0) {
      excluded.add(existingItem.id);
    }

    if (current.isDemoPreview) {
      setState(() {
        _result = MealPlanService.generateDemoPreview(
          kaloriHarian: current.target.kaloriHarian,
          batasGulaGram: current.target.batasGulaGram,
          budgetHarian: current.target.budgetHarian,
          slot: slot,
          excludeMenuIds: excluded.toList(growable: false),
          currentPlan: current,
        );
      });
      return;
    }

    setState(() {
      _shufflingSlot = slot;
      _errorMessage = null;
    });

    try {
      final MealPlanResult updated = await widget.service.generate(
        slot: slot,
        excludeMenuIds: excluded.toList(growable: false),
        budgetHarian: _parseBudget() < 0
            ? current.target.budgetHarian
            : _parseBudget(),
        currentPlan: current,
      );
      if (!mounted) return;
      setState(() {
        _result = updated;
        _shufflingSlot = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _shufflingSlot = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengganti menu: ${error.message}')),
      );
    }
  }

  Future<void> _logSlot(String slot, MealPlanSlotItem item) async {
    final LogMealPlanSlotCallback? callback = widget.onLogSlot;
    if (callback == null || _loggingSlot != null) return;

    setState(() => _loggingSlot = slot);
    try {
      await callback(slot, item);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${item.namaMenu} dicatat ke log ${MasterSlugs.mealTimeLabel(slot)}.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencatat menu: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _loggingSlot = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Auto Meal Plan Harian'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: <Widget>[
          _buildHeaderCard(),
          const SizedBox(height: 12),
          _buildControlCard(),
          if (_isLoadingAll) ...<Widget>[
            const SizedBox(height: 16),
            _buildLoadingCard(),
          ],
          if (_errorMessage != null && !_isLoadingAll) ...<Widget>[
            const SizedBox(height: 14),
            _buildErrorCard(),
          ],
          if (_result == null && !_isLoadingAll && _errorMessage == null) ...<Widget>[
            const SizedBox(height: 16),
            _buildEmptyCard(),
          ],
          if (_result != null && !_isLoadingAll) ...<Widget>[
            const SizedBox(height: 16),
            StaggeredFadeSlide(index: 0, child: _buildSummaryCard(_result!)),
            const SizedBox(height: 12),
            ...MealPlanResult.slotOrder.asMap().entries.map(
              (MapEntry<int, String> entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: StaggeredFadeSlide(
                  index: entry.key + 1,
                  child: _buildSlotCard(entry.value, _result!.plan[entry.value]),
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Catatan: Rencana makan bersifat edukatif (non-diagnostik) berdasarkan target profil & referensi TKPI Kemenkes RI. Kamu bebas mengganti menu sesuai selera.',
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const StatusBadge(
            label: 'FR-17 • Susun Menu 1 Hari Otomatis',
            tone: BadgeTone.primary,
          ),
          const SizedBox(height: 10),
          const Text(
            'Bingung Hari Ini Makan Apa?',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Sekali klik untuk meracik Pagi, Siang, Malam, dan Minuman sesuai target ${widget.targetKaloriHarian} kkal, batas gula ≤ ${widget.batasGulaGram} g, serta budget harianmu.',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            'Budget Harian (Rp)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('meal_plan_budget_input'),
            controller: _budgetController,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: const InputDecoration(
              prefixText: 'Rp ',
              hintText: '40000',
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _budgetPresets.map((int preset) {
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  setState(() {
                    _budgetController.text = '$preset';
                  });
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      formatRupiah(preset),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            key: const Key('meal_plan_generate_button'),
            onPressed: _isLoadingAll ? null : _generateAll,
            icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
            label: Text(
              _isLoadingAll
                  ? 'Menyusun Rencana Makan...'
                  : 'Susunkan Menu Harianku',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: <Widget>[
          Icon(
            Icons.calendar_today_rounded,
            size: 34,
            color: AppColors.primary,
          ),
          SizedBox(height: 10),
          Text(
            'Belum Ada Rencana Menu Hari Ini',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Tekan "Susunkan Menu Harianku" di atas untuk mendapatkan paket makan lengkap beserta tombol Ganti Menu di tiap waktu makan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: <Widget>[
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          SizedBox(height: 12),
          Text(
            'Meracik menu sesuai target kalori, gula, dan budgetmu...',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      key: const Key('meal_plan_error_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.roseBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.roseBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.roseText,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _errorMessage ?? 'Gagal menyusun meal plan.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton(
                key: const Key('meal_plan_retry_button'),
                onPressed: _generateAll,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(110, 44),
                ),
                child: const Text('Coba Lagi'),
              ),
              if (_canOfferDemoPreview)
                ElevatedButton(
                  key: const Key('meal_plan_demo_button'),
                  onPressed: _loadDemoPreview,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(170, 44),
                  ),
                  child: const Text('Lihat Contoh Lokal'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(MealPlanResult result) {
    final MealPlanSummary s = result.summary;
    final MealPlanTarget t = result.target;

    final BadgeTone sugarTone = switch (s.statusGula) {
      'melewati_batas' => BadgeTone.rose,
      'waspada' => BadgeTone.amber,
      _ => BadgeTone.emerald,
    };

    final String sugarLabel = switch (s.statusGula) {
      'melewati_batas' => 'Gula Melewati Batas',
      'waspada' => 'Gula Mendekati Batas',
      _ => 'Gula Aman',
    };

    final bool overBudget =
        t.budgetHarian > 0 && s.totalEstimasiHarga > t.budgetHarian;

    return Container(
      key: const Key('meal_plan_summary_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              const StatusBadge(
                label: 'Ringkasan 1 Hari',
                tone: BadgeTone.primary,
              ),
              StatusBadge(label: sugarLabel, tone: sugarTone, showDot: true),
              if (result.isDemoPreview)
                const StatusBadge(
                  label: 'Contoh Lokal (TKPI)',
                  tone: BadgeTone.neutral,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _metricTile(
                'Total Kalori',
                '${s.totalKalori} / ${t.kaloriHarian} kkal',
              ),
              _metricTile(
                'Total Gula',
                '${s.totalGulaGram.toStringAsFixed(1)} g (${s.totalGulaSdt} sdt)',
              ),
              _metricTile(
                'Total Protein',
                '${s.totalProteinGram.toStringAsFixed(1)} g',
              ),
              _metricTile(
                'Estimasi Biaya',
                '${formatRupiah(s.totalEstimasiHarga)}${overBudget ? ' (di atas budget)' : ''}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSlotCard(String slot, MealPlanSlotItem? item) {
    final bool isShuffling = _shufflingSlot == slot;
    final bool isLogging = _loggingSlot == slot;

    final IconData slotIcon = switch (slot) {
      'pagi' => Icons.wb_sunny_outlined,
      'siang' => Icons.light_mode_outlined,
      'malam' => Icons.nights_stay_outlined,
      _ => Icons.local_cafe_outlined,
    };

    final BadgeTone gradeTone = switch (item?.sugarGrade) {
      'A' || 'B' => BadgeTone.emerald,
      'C' => BadgeTone.amber,
      'D' => BadgeTone.rose,
      _ => BadgeTone.neutral,
    };

    return Container(
      key: Key('meal_plan_slot_$slot'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(slotIcon, size: 17, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    MasterSlugs.mealTimeLabel(slot),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              if (item?.sugarGrade != null && item!.sugarGrade!.isNotEmpty)
                StatusBadge(label: 'Grade ${item.sugarGrade}', tone: gradeTone),
              if (item?.kategoriPenyajian != null &&
                  item!.kategoriPenyajian!.isNotEmpty)
                StatusBadge(
                  label: item.kategoriPenyajian == 'masak'
                      ? 'Masak Sendiri'
                      : 'Beli Sehat',
                  tone: item.kategoriPenyajian == 'masak'
                      ? BadgeTone.primary
                      : BadgeTone.amber,
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (item == null) ...<Widget>[
            const Text(
              'Belum ada rekomendasi menu cocok untuk slot ini.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ] else ...<Widget>[
            Text(
              item.namaMenu,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${item.kaloriKkal} kkal • Gula ${item.gulaGram.toStringAsFixed(1)} g • Protein ${item.proteinGram.toStringAsFixed(1)} g • ${formatRupiah(item.estimasiHarga)}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
            if (item.sumberGizi != null && item.sumberGizi!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                'Sumber: ${item.sumberGizi}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton.icon(
                key: Key('meal_plan_shuffle_$slot'),
                onPressed: isShuffling ? null : () => _shuffleSlot(slot),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(124, 44),
                ),
                icon: isShuffling
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.shuffle_rounded, size: 17),
                label: Text(isShuffling ? 'Mengganti...' : 'Ganti Menu'),
              ),
              if (item != null && widget.onLogSlot != null)
                ElevatedButton.icon(
                  key: Key('meal_plan_log_$slot'),
                  onPressed: isLogging ? null : () => _logSlot(slot, item),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(124, 44),
                  ),
                  icon: const Icon(Icons.add_task_rounded, size: 17),
                  label: Text(isLogging ? 'Menyimpan...' : 'Catat'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
