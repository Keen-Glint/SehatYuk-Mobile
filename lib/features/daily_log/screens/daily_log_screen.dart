import 'package:flutter/material.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/nutrition_utils.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../habits/models/weekly_trend.dart';
import '../models/daily_log_models.dart';
import '../services/daily_log_service.dart';
import '../state/daily_log_controller.dart';

class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({
    super.key,
    required this.controller,
  });

  final DailyLogController controller;

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen> {
  final TextEditingController _bbController = TextEditingController();
  final TextEditingController _airController = TextEditingController();
  final TextEditingController _tidurController = TextEditingController();
  final TextEditingController _aktivitasController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();

  final TextEditingController _foodNameController = TextEditingController();
  final TextEditingController _foodPorsiController =
      TextEditingController(text: '1');
  final TextEditingController _foodKaloriController =
      TextEditingController(text: '0');
  final TextEditingController _foodGulaController =
      TextEditingController(text: '0');
  final TextEditingController _foodPriceController =
      TextEditingController(text: '0');

  Set<String> _selectedIngredients = <String>{};
  String _selectedWaktuMakan = 'siang';
  bool _showIngredientsPicker = false;
  String? _checkInFeedback;
  String? _foodFormError;
  bool _syncedFromRecord = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerUpdated);
    widget.controller.loadToday();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerUpdated);
    _bbController.dispose();
    _airController.dispose();
    _tidurController.dispose();
    _aktivitasController.dispose();
    _budgetController.dispose();
    _foodNameController.dispose();
    _foodPorsiController.dispose();
    _foodKaloriController.dispose();
    _foodGulaController.dispose();
    _foodPriceController.dispose();
    super.dispose();
  }

  void _onControllerUpdated() {
    final DailyLogRecord? record = widget.controller.record;
    if (record != null && !_syncedFromRecord) {
      _populateForm(record);
      _syncedFromRecord = true;
    }
  }

  void _populateForm(DailyLogRecord record) {
    _bbController.text = record.beratBadanHariIni == null
        ? ''
        : record.beratBadanHariIni!.toStringAsFixed(1);
    _airController.text = '${record.airMl}';
    _tidurController.text = record.durasiTidur == 0
        ? ''
        : record.durasiTidur.toStringAsFixed(1);
    _aktivitasController.text = '${record.aktivitasMenit}';
    _budgetController.text = '${record.budgetAwal}';
    _selectedIngredients = record.bahanTersedia.toSet();
  }

  void _addWater(int deltaMl) {
    final int current = int.tryParse(_airController.text.trim()) ?? 0;
    setState(() {
      _airController.text = '${current + deltaMl}';
    });
  }

  Future<void> _saveCheckIn() async {
    final double? bb = _bbController.text.trim().isEmpty
        ? null
        : double.tryParse(_bbController.text.trim().replaceAll(',', '.'));
    final int? airMl = int.tryParse(_airController.text.trim());
    final double? tidur = _tidurController.text.trim().isEmpty
        ? 0.0
        : double.tryParse(_tidurController.text.trim().replaceAll(',', '.'));
    final int? aktivitas = int.tryParse(_aktivitasController.text.trim());
    final int? budgetAwal = int.tryParse(_budgetController.text.trim());

    if ((_bbController.text.trim().isNotEmpty && bb == null) ||
        airMl == null ||
        tidur == null ||
        aktivitas == null ||
        budgetAwal == null) {
      setState(() {
        _checkInFeedback =
            'Pastikan BB, air, tidur, aktivitas, dan anggaran diisi angka yang valid.';
      });
      return;
    }

    setState(() => _checkInFeedback = null);

    try {
      await widget.controller.saveCheckIn(
        beratBadanHariIni: bb,
        airMl: airMl,
        durasiTidur: tidur,
        aktivitasMenit: aktivitas,
        budgetAwal: budgetAwal,
        bahanTersedia: _selectedIngredients.toList(growable: false),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Check-In harian berhasil disimpan.'),
          duration: Duration(seconds: 2),
        ),
      );
    } on DailyLogValidationException catch (error) {
      if (!mounted) return;
      setState(() => _checkInFeedback = error.message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _checkInFeedback = error.message);
    }
  }

  Future<void> _submitFoodLog() async {
    final double? porsi =
        double.tryParse(_foodPorsiController.text.trim().replaceAll(',', '.'));
    final int? kalori = int.tryParse(_foodKaloriController.text.trim());
    final double? gula =
        double.tryParse(_foodGulaController.text.trim().replaceAll(',', '.'));
    final int? harga = int.tryParse(_foodPriceController.text.trim());

    if (porsi == null || kalori == null || gula == null || harga == null) {
      setState(() {
        _foodFormError =
            'Masukkan angka yang valid untuk porsi, kalori, gula, dan harga.';
      });
      return;
    }

    setState(() => _foodFormError = null);

    try {
      await widget.controller.addFoodLog(
        menuId: null,
        namaMakanan: _foodNameController.text,
        waktuMakan: _selectedWaktuMakan,
        hargaAktual: harga,
        porsi: porsi,
        kaloriPerPorsi: kalori,
        gulaPerPorsiGram: gula,
      );
      if (!mounted) return;
      _foodNameController.clear();
      _foodPorsiController.text = '1';
      _foodKaloriController.text = '0';
      _foodGulaController.text = '0';
      _foodPriceController.text = '0';
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Catatan makan berhasil ditambahkan.'),
          duration: Duration(seconds: 2),
        ),
      );
    } on DailyLogValidationException catch (error) {
      if (!mounted) return;
      setState(() => _foodFormError = error.message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _foodFormError = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, _) {
        if (widget.controller.isLoading && widget.controller.record == null) {
          return const LoadingStateView(
            message: 'Memuat catatan harian SehatYuk...',
          );
        }

        if (widget.controller.errorMessage != null &&
            widget.controller.record == null) {
          return ErrorStateView(
            message: widget.controller.errorMessage!,
            onRetry: () {
              _syncedFromRecord = false;
              widget.controller.loadToday();
            },
          );
        }

        final DailyLogRecord record = widget.controller.record ??
            DailyLogRecord.emptyForDate(
              DailyLogService.todayDateKey(),
              defaultBudget: widget.controller.defaultBudget,
            );

        final List<RadarCard> radarCards = DailyLogService.evaluateLocalRadar(
          record: record,
          targetAirMl: widget.controller.targetAirMl,
          targetTidurJam: widget.controller.targetTidurJam,
          batasGulaGram: widget.controller.batasGulaGram,
        );

        return RefreshIndicator(
          onRefresh: () async {
            _syncedFromRecord = false;
            await widget.controller.loadToday();
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              _buildQuotaSummaryCard(record),
              const SizedBox(height: 12),
              _buildRadarSection(radarCards),
              const SizedBox(height: 14),
              _buildFoodLogFormCard(),
              const SizedBox(height: 14),
              _buildFoodLogListCard(record),
              const SizedBox(height: 14),
              _buildCheckInCard(record),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuotaSummaryCard(DailyLogRecord record) {
    final (BadgeTone budgetTone, String budgetLabel) =
        switch (record.budgetStatus) {
      'over_budget' => (BadgeTone.rose, 'Melewati Anggaran'),
      'survival_mode' => (BadgeTone.amber, 'Mode Tanggal Tua'),
      _ => (BadgeTone.emerald, 'Anggaran Aman'),
    };

    final String sugarStatus = DailyLogRecord.resolveQuotaStatus(
      record.totalGulaGram,
      widget.controller.batasGulaGram.toDouble(),
    );
    final String calorieStatus = DailyLogRecord.resolveQuotaStatus(
      record.totalKalori.toDouble(),
      widget.controller.targetKaloriKkal.toDouble(),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                StatusBadge(label: budgetLabel, tone: budgetTone),
                StatusBadge(
                  label: record.isLocalOnly ? 'Data Perangkat' : 'Sinkron API',
                  tone: record.isLocalOnly
                      ? BadgeTone.neutral
                      : BadgeTone.primary,
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Sisa Anggaran Hari Ini',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              formatRupiah(record.sisaAnggaran),
              key: const Key('daily_remaining_budget'),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: record.sisaAnggaran < 0
                    ? AppColors.roseText
                    : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Awal ${formatRupiah(record.budgetAwal)} • Terpakai ${formatRupiah(record.totalPengeluaran)}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 12),
            _QuotaProgressRow(
              label: 'Gula Harian',
              valueText:
                  '${NutritionCalculator.formatSugarWithTeaspoons(record.totalGulaGram)} / ${widget.controller.batasGulaGram} g',
              ratio: widget.controller.batasGulaGram > 0
                  ? (record.totalGulaGram / widget.controller.batasGulaGram)
                  : 0.0,
              status: sugarStatus,
            ),
            const SizedBox(height: 12),
            _QuotaProgressRow(
              label: 'Kalori Harian',
              valueText:
                  '${record.totalKalori} / ${widget.controller.targetKaloriKkal} kkal',
              ratio: widget.controller.targetKaloriKkal > 0
                  ? (record.totalKalori / widget.controller.targetKaloriKkal)
                  : 0.0,
              status: calorieStatus,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadarSection(List<RadarCard> cards) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...cards.map((RadarCard card) {
          final (Color bg, Color border, Color text) = switch (card.tone) {
            'success' => (
                AppColors.emeraldBg,
                AppColors.emeraldBorder,
                AppColors.emeraldText,
              ),
            'amber' => (
                AppColors.amberBg,
                AppColors.amberBorder,
                AppColors.amberText,
              ),
            'info' => (
                AppColors.primarySoft,
                AppColors.primaryBorder,
                AppColors.primary,
              ),
            _ => (AppColors.surface, AppColors.border, AppColors.textPrimary),
          };
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    card.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    card.message,
                    style: TextStyle(fontSize: 12, color: text, height: 1.4),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildFoodLogFormCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Catat Makan & Minuman',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <(String, String)>[
                ('pagi', 'Pagi'),
                ('siang', 'Siang'),
                ('malam', 'Malam'),
                ('minuman_camilan', 'Camilan'),
              ].map(((String, String) item) {
                final bool selected = _selectedWaktuMakan == item.$1;
                return InkWell(
                  key: Key('waktu_chip_${item.$1}'),
                  onTap: () => setState(() => _selectedWaktuMakan = item.$1),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color:
                          selected ? AppColors.primarySoft : AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : AppColors.inputBorder,
                      ),
                    ),
                    child: Text(
                      item.$2,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('food_name_input'),
              controller: _foodNameController,
              decoration: const InputDecoration(
                labelText: 'Nama Makanan / Minuman',
                hintText: 'Contoh: Nasi Dada Ayam / Kopi Susu',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('food_price_input'),
                    controller: _foodPriceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(signed: true),
                    decoration: const InputDecoration(
                      labelText: 'Harga (Rp)',
                      hintText: '0',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  key: const Key('food_price_zero_button'),
                  onPressed: () {
                    setState(() => _foodPriceController.text = '0');
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Text('Rp0 Stok'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('food_porsi_input'),
                    controller: _foodPorsiController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Porsi',
                      hintText: '1',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const Key('food_kalori_input'),
                    controller: _foodKaloriController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Kalori (kkal)',
                      hintText: '350',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('food_gula_input'),
              controller: _foodGulaController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Gula per Porsi (gram, opsional)',
                hintText: 'Contoh: 12 (1 sdt ≈ 4 gram)',
              ),
            ),
            if (_foodFormError != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _foodFormError!,
                key: const Key('food_form_error'),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.roseText,
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('submit_food_log_button'),
                onPressed: widget.controller.isSaving ? null : _submitFoodLog,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Catat ke Log Makan'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodLogListCard(DailyLogRecord record) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Riwayat Makan Hari Ini',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(
                  label: '${record.foodLogs.length} item',
                  tone: BadgeTone.primary,
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (record.foodLogs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Belum ada catatan makan hari ini. Catat di atas atau langsung dari detail menu katalog.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                    height: 1.45,
                  ),
                ),
              )
            else
              ...record.foodLogs.map(
                (FoodLogEntry entry) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '${entry.displayName} (${entry.porsi % 1 == 0 ? entry.porsi.toInt() : entry.porsi}x)',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${entry.waktuMakanLabel} • ${entry.hargaAktual == 0 ? 'Rp0 (Stok)' : formatRupiah(entry.hargaAktual)}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (entry.kaloriAktual > 0 ||
                                  entry.gulaAktualGram > 0) ...<Widget>[
                                const SizedBox(height: 4),
                                Text(
                                  '${entry.kaloriAktual} kkal • Gula ${NutritionCalculator.formatSugarWithTeaspoons(entry.gulaAktualGram)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          tooltip: 'Hapus catatan makan',
                          onPressed: () =>
                              widget.controller.deleteFoodLog(entry.id),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.roseText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckInCard(DailyLogRecord record) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Check-In Kebiasaan (${record.tanggal})',
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Catat air minum, tidur, olahraga, dan anggaran harianmu.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('checkin_air_input'),
                    controller: _airController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Air Minum (ml)',
                      helperText: 'Target ${widget.controller.targetAirMl} ml',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  key: const Key('add_water_250_button'),
                  onPressed: () => _addWater(250),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Text('+250ml'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('checkin_tidur_input'),
                    controller: _tidurController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Tidur (jam)',
                      hintText: '7.5',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('checkin_aktivitas_input'),
                    controller: _aktivitasController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Olahraga (mnt)',
                      hintText: '30',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('checkin_budget_input'),
                    controller: _budgetController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Budget (Rp)',
                      hintText: '25000',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('checkin_bb_input'),
                    controller: _bbController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'BB (kg, opsional)',
                      hintText: '64.5',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: () {
                setState(() {
                  _showIngredientsPicker = !_showIngredientsPicker;
                });
              },
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Bahan di Rumah (${_selectedIngredients.length} dipilih)',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Icon(
                      _showIngredientsPicker
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
            if (_showIngredientsPicker) ...<Widget>[
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: MasterSlugs.bahanUtama.map((SlugOption item) {
                  final bool selected =
                      _selectedIngredients.contains(item.slug);
                  return InkWell(
                    onTap: () {
                      setState(() {
                        if (selected) {
                          _selectedIngredients.remove(item.slug);
                        } else {
                          _selectedIngredients.add(item.slug);
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primarySoft
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.inputBorder,
                        ),
                      ),
                      child: Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
            ],
            if (_checkInFeedback != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _checkInFeedback!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.roseText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('save_checkin_button'),
                onPressed: widget.controller.isSaving ? null : _saveCheckIn,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('Simpan Check-In'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuotaProgressRow extends StatelessWidget {
  const _QuotaProgressRow({
    required this.label,
    required this.valueText,
    required this.ratio,
    required this.status,
  });

  final String label;
  final String valueText;
  final double ratio;
  final String status; // 'aman' | 'waspada' | 'melewati_batas'

  @override
  Widget build(BuildContext context) {
    final (BadgeTone tone, String statusLabel, Color barColor) =
        switch (status) {
      'melewati_batas' => (
          BadgeTone.rose,
          'Melewati Batas',
          AppColors.roseText,
        ),
      'waspada' => (
          BadgeTone.amber,
          'Waspada',
          AppColors.amberDot,
        ),
      _ => (
          BadgeTone.emerald,
          'Aman',
          AppColors.emeraldText,
        ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(label: statusLabel, tone: tone),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: AppColors.surfaceMuted,
            color: barColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          valueText,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
