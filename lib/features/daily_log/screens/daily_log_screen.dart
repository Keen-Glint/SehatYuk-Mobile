import 'package:flutter/material.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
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
  final TextEditingController _airController = TextEditingController();
  final TextEditingController _tidurController = TextEditingController();
  final TextEditingController _aktivitasController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();

  final TextEditingController _foodNameController = TextEditingController();
  final TextEditingController _foodPriceController =
      TextEditingController(text: '0');

  Set<String> _selectedIngredients = <String>{};
  String _selectedWaktuMakan = 'siang';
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
    _airController.dispose();
    _tidurController.dispose();
    _aktivitasController.dispose();
    _budgetController.dispose();
    _foodNameController.dispose();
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
    final int? airMl = int.tryParse(_airController.text.trim());
    final double? tidur = _tidurController.text.trim().isEmpty
        ? 0.0
        : double.tryParse(_tidurController.text.trim().replaceAll(',', '.'));
    final int? aktivitas = int.tryParse(_aktivitasController.text.trim());
    final int? budgetAwal = int.tryParse(_budgetController.text.trim());

    if (airMl == null ||
        tidur == null ||
        aktivitas == null ||
        budgetAwal == null) {
      setState(() {
        _checkInFeedback =
            'Pastikan air, durasi tidur, aktivitas, dan anggaran diisi dengan angka yang valid.';
      });
      return;
    }

    setState(() => _checkInFeedback = null);

    try {
      await widget.controller.saveCheckIn(
        airMl: airMl,
        durasiTidur: tidur,
        aktivitasMenit: aktivitas,
        budgetAwal: budgetAwal,
        bahanTersedia: _selectedIngredients.toList(growable: false),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Daily Check-In hari ini berhasil disimpan.'),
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
    final int? harga = int.tryParse(_foodPriceController.text.trim());
    if (harga == null) {
      setState(() {
        _foodFormError = 'Masukkan angka harga aktual (0 jika masak dari stok).';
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
      );
      if (!mounted) return;
      _foodNameController.clear();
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
        );

        return RefreshIndicator(
          onRefresh: () async {
            _syncedFromRecord = false;
            await widget.controller.loadToday();
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              _buildBudgetSummaryCard(record),
              const SizedBox(height: 14),
              _buildRadarSection(radarCards),
              const SizedBox(height: 16),
              _buildCheckInCard(record),
              const SizedBox(height: 16),
              _buildFoodLogFormCard(),
              const SizedBox(height: 16),
              _buildFoodLogListCard(record),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBudgetSummaryCard(DailyLogRecord record) {
    final (BadgeTone tone, String label) = switch (record.budgetStatus) {
      'over_budget' => (BadgeTone.rose, 'Melewati Anggaran'),
      'survival_mode' => (BadgeTone.amber, 'Mode Tanggal Tua'),
      _ => (BadgeTone.emerald, 'Anggaran Aman'),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                StatusBadge(label: label, tone: tone),
                const Spacer(),
                if (record.isLocalOnly)
                  const StatusBadge(
                    label: 'Tersimpan di Perangkat',
                    tone: BadgeTone.neutral,
                  )
                else
                  const StatusBadge(
                    label: 'Tersinkron API',
                    tone: BadgeTone.primary,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Sisa Anggaran Hari Ini',
              style: const TextStyle(
                fontSize: 12.5,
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
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Budget awal: ${formatRupiah(record.budgetAwal)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  'Terpakai: ${formatRupiah(record.totalPengeluaran)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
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
        const Text(
          'Radar Kebiasaan Hari Ini (Non-Diagnostik)',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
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
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    card.message,
                    style: TextStyle(fontSize: 12.5, color: text, height: 1.4),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCheckInCard(DailyLogRecord record) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const StatusBadge(
              label: 'Langkah 1 • Daily Check-In',
              tone: BadgeTone.primary,
            ),
            const SizedBox(height: 10),
            Text(
              'Check-In Kebiasaan (${record.tanggal})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Row(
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
                      labelText: 'Durasi Tidur (jam)',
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
                      labelText: 'Olahraga (menit)',
                      hintText: '30',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('checkin_budget_input'),
              controller: _budgetController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Anggaran Hari Ini (Rp)',
                hintText: '25000',
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Bahan Tersedia Hari Ini (Master Slug)',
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
              children: MasterSlugs.bahanUtama.map((SlugOption item) {
                final bool selected = _selectedIngredients.contains(item.slug);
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
            if (_checkInFeedback != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _checkInFeedback!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.roseText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('save_checkin_button'),
                onPressed: widget.controller.isSaving ? null : _saveCheckIn,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('Simpan Daily Check-In'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodLogFormCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const StatusBadge(
              label: 'Langkah 2 • Catat Makan (Food Log)',
              tone: BadgeTone.emerald,
            ),
            const SizedBox(height: 10),
            const Text(
              'Tambah Catatan Makan / Minuman',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <(String, String)>[
                ('pagi', 'Pagi'),
                ('siang', 'Siang'),
                ('malam', 'Malam'),
                ('camilan', 'Camilan'),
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
                        fontSize: 13,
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
                hintText: 'Contoh: Nasi Telur Orak-Arik',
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
                      labelText: 'Harga Aktual (Rp)',
                      hintText: '0 untuk masak dari stok',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  key: const Key('food_price_zero_button'),
                  onPressed: () {
                    setState(() => _foodPriceController.text = '0');
                  },
                  child: const Text('Rp0 (Stok)'),
                ),
              ],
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
                StatusBadge(
                  label: '${record.foodLogs.length} catatan',
                  tone: BadgeTone.primary,
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (record.foodLogs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Belum ada catatan makan hari ini. Tambahkan di atas atau langsung dari detail menu.',
                  style: TextStyle(
                    fontSize: 13,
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
                                entry.displayName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${entry.waktuMakanLabel} • ${entry.hargaAktual == 0 ? 'Rp0 (Stok)' : formatRupiah(entry.hargaAktual)}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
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
}
