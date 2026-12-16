import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/sugar_label_result.dart';
import '../services/sugar_label_service.dart';

typedef LogSugarLabelCallback = Future<void> Function(SugarLabelResult result);

class SugarLabelScreen extends StatefulWidget {
  const SugarLabelScreen({
    super.key,
    required this.service,
    required this.userSugarLimitGram,
    this.onLogResult,
  });

  final SugarLabelService service;
  final int userSugarLimitGram;
  final LogSugarLabelCallback? onLogResult;

  @override
  State<SugarLabelScreen> createState() => _SugarLabelScreenState();
}

class _SugarLabelScreenState extends State<SugarLabelScreen> {
  final TextEditingController _nameController =
      TextEditingController(text: 'Teh Kemasan 500ml');
  final TextEditingController _sugarPerServingController =
      TextEditingController(text: '12');
  final TextEditingController _servingsController =
      TextEditingController(text: '2');
  final TextEditingController _caloriesPerServingController =
      TextEditingController(text: '60');

  SugarLabelResult? _result;
  bool _isSubmitting = false;
  String? _formError;

  @override
  void dispose() {
    _nameController.dispose();
    _sugarPerServingController.dispose();
    _servingsController.dispose();
    _caloriesPerServingController.dispose();
    super.dispose();
  }

  void _applyPreset({
    required String name,
    required String sugar,
    required String servings,
    required String calories,
  }) {
    setState(() {
      _nameController.text = name;
      _sugarPerServingController.text = sugar;
      _servingsController.text = servings;
      _caloriesPerServingController.text = calories;
      _formError = null;
    });
    _submit();
  }

  Future<void> _submit() async {
    final double? sugar = double.tryParse(
      _sugarPerServingController.text.trim().replaceAll(',', '.'),
    );
    final double? servings = double.tryParse(
      _servingsController.text.trim().replaceAll(',', '.'),
    );
    final int? calories =
        int.tryParse(_caloriesPerServingController.text.trim());

    if (sugar == null || servings == null || calories == null) {
      setState(() {
        _formError =
            'Pastikan gula per sajian, jumlah sajian, dan kalori diisi dengan angka yang valid.';
      });
      return;
    }

    setState(() {
      _formError = null;
      _isSubmitting = true;
    });

    try {
      final SugarLabelResult result = await widget.service.checkLabel(
        namaProduk: _nameController.text,
        gulaPerSajianGram: sugar,
        jumlahSajian: servings,
        kaloriPerSajian: calories,
        batasGulaUserGram: widget.userSugarLimitGram,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _isSubmitting = false;
      });
    } on SugarLabelValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _formError = error.message;
        _isSubmitting = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _formError = error.message;
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const BrandLogo(subtitle: 'Cek Label Gula'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            _buildFormCard(),
            if (_result != null) ...<Widget>[
              const SizedBox(height: 14),
              _buildResultCard(_result!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const StatusBadge(
              label: 'Anti Jebakan Sajian • Grade A–D',
              tone: BadgeTone.primary,
            ),
            const SizedBox(height: 10),
            const Text(
              'Hitung Total Gula Kemasan',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Banyak minuman botol menulis gula untuk 1 sajian, padahal 1 botol berisi 2–2,5 sajian.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _PresetPill(
                  label: 'Teh Botol 500ml',
                  onTap: () => _applyPreset(
                    name: 'Teh Kemasan 500ml',
                    sugar: '12',
                    servings: '2',
                    calories: '60',
                  ),
                ),
                _PresetPill(
                  label: 'Kopi Susu Botol',
                  onTap: () => _applyPreset(
                    name: 'Kopi Susu Kemasan 250ml',
                    sugar: '18',
                    servings: '1',
                    calories: '160',
                  ),
                ),
                _PresetPill(
                  label: 'Teh Tawar',
                  onTap: () => _applyPreset(
                    name: 'Teh Tawar Kemasan',
                    sugar: '0',
                    servings: '1',
                    calories: '0',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('label_name_input'),
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Produk Kemasan',
                hintText: 'Contoh: Teh Kemasan 500ml',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('label_sugar_input'),
                    controller: _sugarPerServingController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Gula/Sajian (g)',
                      hintText: '12',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('label_servings_input'),
                    controller: _servingsController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Jumlah Sajian',
                      hintText: '2',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('label_calories_input'),
              controller: _caloriesPerServingController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Kalori per Sajian (kkal)',
                hintText: '60',
              ),
            ),
            if (_formError != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _formError!,
                key: const Key('label_form_error'),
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
                key: const Key('label_check_submit_button'),
                onPressed: _isSubmitting ? null : _submit,
                icon: const Icon(Icons.calculate_outlined, size: 18),
                label: Text(_isSubmitting ? 'Menghitung...' : 'Cek Grade Gula'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(SugarLabelResult result) {
    final BadgeTone gradeTone = switch (result.sugarGrade.toUpperCase()) {
      'A' => BadgeTone.emerald,
      'B' => BadgeTone.primary,
      'C' => BadgeTone.amber,
      _ => BadgeTone.rose,
    };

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
                StatusBadge(
                  label: 'Grade ${result.sugarGrade.toUpperCase()}',
                  tone: gradeTone,
                  showDot: true,
                ),
                StatusBadge(
                  label: '${result.totalKaloriKkal} kkal',
                  tone: BadgeTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              result.namaProduk,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Total Gula: ${result.totalGulaGram} g (≈ ${result.totalGulaSdt} sdt)',
              key: const Key('label_total_sugar_text'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            if (result.peringatanSajian != null &&
                result.peringatanSajian!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.roseBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.roseBorder),
                ),
                child: Text(
                  result.peringatanSajian!,
                  key: const Key('label_serving_warning'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.roseText,
                    height: 1.4,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _PercentTile(
                    label: 'Batas WHO (25g)',
                    percent: '${result.persenBatasWho25g}%',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PercentTile(
                    label: 'Kemenkes (50g)',
                    percent: '${result.persenBatasKemenkes50g}%',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              result.rekomendasiEdukatif,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sumber: ${result.sumberReferensi}',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textMuted,
              ),
            ),
            if (widget.onLogResult != null) ...<Widget>[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('label_log_button'),
                  onPressed: () async {
                    await widget.onLogResult!(result);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '"${result.namaProduk}" dicatat ke Log Makan hari ini.',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_task_rounded, size: 18),
                  label: const Text('Catat ke Log Makan Hari Ini'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PresetPill extends StatelessWidget {
  const _PresetPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _PercentTile extends StatelessWidget {
  const _PercentTile({
    required this.label,
    required this.percent,
  });

  final String label;
  final String percent;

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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            percent,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
