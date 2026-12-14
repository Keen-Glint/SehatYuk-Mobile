import 'package:flutter/material.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/nutrition_utils.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/body_profile.dart';
import '../services/profile_service.dart';
import '../state/profile_controller.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.controller,
  });

  final ProfileController controller;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _tbController = TextEditingController();
  final TextEditingController _bbController = TextEditingController();
  final TextEditingController _targetBbController = TextEditingController();
  final TextEditingController _usiaController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();

  String _jenisKelamin = 'pria';
  String _levelAktivitas = 'sedang';
  String _tujuanDiet = 'jaga_bb';
  Set<String> _alatMasak = <String>{'rice_cooker'};
  String? _formError;

  @override
  void initState() {
    super.initState();
    _syncFromProfile(widget.controller.profile);
  }

  @override
  void dispose() {
    _tbController.dispose();
    _bbController.dispose();
    _targetBbController.dispose();
    _usiaController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _syncFromProfile(BodyProfile profile) {
    _tbController.text = profile.tinggiBadanCm.toStringAsFixed(0);
    _bbController.text = profile.beratBadanKg.toStringAsFixed(1);
    _targetBbController.text = profile.targetBeratKg.toStringAsFixed(1);
    _usiaController.text = '${profile.usia}';
    _budgetController.text = '${profile.budgetHarianDefault}';
    _jenisKelamin = profile.jenisKelamin;
    _levelAktivitas = profile.levelAktivitas;
    _tujuanDiet = profile.tujuanDiet;
    _alatMasak = profile.alatMasak.toSet();
  }

  NutritionTargets _previewTargets() {
    final double tb =
        double.tryParse(_tbController.text.trim().replaceAll(',', '.')) ??
            widget.controller.profile.tinggiBadanCm;
    final double bb =
        double.tryParse(_bbController.text.trim().replaceAll(',', '.')) ??
            widget.controller.profile.beratBadanKg;
    final int usia = int.tryParse(_usiaController.text.trim()) ??
        widget.controller.profile.usia;

    return NutritionCalculator.calculate(
      tinggiBadanCm: tb > 0 ? tb : 168.0,
      beratBadanKg: bb > 0 ? bb : 65.0,
      usia: usia > 0 ? usia : 22,
      jenisKelamin: _jenisKelamin,
      levelAktivitas: _levelAktivitas,
      tujuanDiet: _tujuanDiet,
    );
  }

  void _toggleTool(String slug) {
    setState(() {
      if (slug == 'tanpa_alat') {
        _alatMasak = _alatMasak.contains('tanpa_alat')
            ? <String>{}
            : <String>{'tanpa_alat'};
      } else {
        final Set<String> next = Set<String>.from(_alatMasak)
          ..remove('tanpa_alat');
        if (next.contains(slug)) {
          next.remove(slug);
        } else {
          next.add(slug);
        }
        _alatMasak = next;
      }
    });
  }

  Future<void> _saveProfile() async {
    final double? tb =
        double.tryParse(_tbController.text.trim().replaceAll(',', '.'));
    final double? bb =
        double.tryParse(_bbController.text.trim().replaceAll(',', '.'));
    final double? targetBb =
        double.tryParse(_targetBbController.text.trim().replaceAll(',', '.'));
    final int? usia = int.tryParse(_usiaController.text.trim());
    final int? budget = int.tryParse(_budgetController.text.trim());

    if (tb == null ||
        bb == null ||
        targetBb == null ||
        usia == null ||
        budget == null) {
      setState(() {
        _formError =
            'Pastikan tinggi, berat, target berat, usia, dan anggaran diisi dengan angka yang valid.';
      });
      return;
    }

    setState(() => _formError = null);

    try {
      final BodyProfile next = widget.controller.profile.copyWith(
        tinggiBadanCm: tb,
        beratBadanKg: bb,
        targetBeratKg: targetBb,
        usia: usia,
        jenisKelamin: _jenisKelamin,
        levelAktivitas: _levelAktivitas,
        tujuanDiet: _tujuanDiet,
        alatMasak: _alatMasak.isEmpty
            ? const <String>['tanpa_alat']
            : _alatMasak.toList(growable: false),
        budgetHarianDefault: budget,
      );

      await widget.controller.saveProfile(next);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil tubuh & target gizi berhasil disimpan.'),
          duration: Duration(seconds: 2),
        ),
      );
    } on ProfileValidationException catch (error) {
      if (!mounted) return;
      setState(() => _formError = error.message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _formError = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final NutritionTargets targets = _previewTargets();

    return Scaffold(
      appBar: AppBar(
        title: const BrandLogo(
          subtitle: 'Profil & Target Gizi',
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            _buildResultSummaryCard(targets),
            const SizedBox(height: 16),
            _buildFormCard(),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: const Text(
                'Panduan Edukatif: Perhitungan IMT Kemenkes RI, kalori Mifflin-St Jeor, dan batas gula harian bersifat non-diagnostik untuk perencanaan pola makan harian.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.primary,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultSummaryCard(NutritionTargets targets) {
    final BadgeTone imtTone = targets.saranTujuanDiet == 'jaga_bb'
        ? BadgeTone.emerald
        : BadgeTone.amber;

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
                const StatusBadge(
                  label: 'Target Proporsi Tubuh',
                  tone: BadgeTone.primary,
                ),
                StatusBadge(label: targets.kategoriImt, tone: imtTone),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  'IMT ${targets.imt.toStringAsFixed(1)}',
                  key: const Key('profile_imt_value'),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'BB Ideal: ${targets.bbIdealMinKg}–${targets.bbIdealMaxKg} kg',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: _TargetTile(
                    label: 'Target Kalori',
                    value: '${targets.targetKaloriKkal} kkal',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TargetTile(
                    label: 'Target Protein',
                    value: '${targets.targetProteinGram} g/hari',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: _TargetTile(
                    label: 'Batas Gula',
                    value: NutritionCalculator.formatSugarWithTeaspoons(
                      targets.batasGulaGram.toDouble(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TargetTile(
                    label: 'Target Air',
                    value: '${targets.targetAirMl} ml/hari',
                  ),
                ),
              ],
            ),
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
            const Text(
              'Data Tubuh & Preferensi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('profile_tb_input'),
                    controller: _tbController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Tinggi (cm)',
                      hintText: '168',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('profile_bb_input'),
                    controller: _bbController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Berat (kg)',
                      hintText: '65',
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
                    key: const Key('profile_target_bb_input'),
                    controller: _targetBbController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Target BB (kg)',
                      hintText: '60',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('profile_usia_input'),
                    controller: _usiaController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Usia (thn)',
                      hintText: '22',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Jenis Kelamin',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: _ChoicePill(
                    key: const Key('gender_pria'),
                    label: 'Pria',
                    selected: _jenisKelamin == 'pria',
                    expand: true,
                    onTap: () => setState(() => _jenisKelamin = 'pria'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ChoicePill(
                    key: const Key('gender_wanita'),
                    label: 'Wanita',
                    selected: _jenisKelamin == 'wanita',
                    expand: true,
                    onTap: () => setState(() => _jenisKelamin = 'wanita'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Level Aktivitas',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MasterSlugs.levelAktivitas
                  .map(
                    (SlugOption opt) => _ChoicePill(
                      key: Key('activity_${opt.slug}'),
                      label: opt.label,
                      selected: _levelAktivitas == opt.slug,
                      onTap: () => setState(() => _levelAktivitas = opt.slug),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 14),
            const Text(
              'Tujuan Diet',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MasterSlugs.tujuanDiet
                  .map(
                    (SlugOption opt) => _ChoicePill(
                      key: Key('goal_${opt.slug}'),
                      label: opt.label,
                      selected: _tujuanDiet == opt.slug,
                      onTap: () => setState(() => _tujuanDiet = opt.slug),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('profile_budget_input'),
              controller: _budgetController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Budget Harian Default (Rp)',
                helperText:
                    'Format: ${formatRupiah(int.tryParse(_budgetController.text.trim()) ?? 0)}',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            const Text(
              'Alat Masak Dimiliki',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MasterSlugs.alatMasak
                  .map(
                    (SlugOption opt) => _ChoicePill(
                      label: opt.label,
                      selected: _alatMasak.contains(opt.slug),
                      onTap: () => _toggleTool(opt.slug),
                    ),
                  )
                  .toList(growable: false),
            ),
            if (_formError != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _formError!,
                key: const Key('profile_form_error'),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.roseText,
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('save_profile_button'),
                onPressed: widget.controller.isSaving ? null : _saveProfile,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(
                  widget.controller.isSaving
                      ? 'Menyimpan...'
                      : 'Simpan Profil',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetTile extends StatelessWidget {
  const _TargetTile({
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
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.expand = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        alignment: expand ? Alignment.center : null,
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.inputBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (selected) ...<Widget>[
              const Icon(Icons.check_rounded, size: 15, color: AppColors.primary),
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
                  color: selected ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
