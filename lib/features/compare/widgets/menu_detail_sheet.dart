import 'package:flutter/material.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/nutrition_utils.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/menu_item.dart';

Future<void> showMenuDetailSheet(
  BuildContext context,
  MenuItem menu, {
  Future<void> Function(MenuItem menu)? onLogMenu,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (BuildContext sheetContext) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (BuildContext context, ScrollController scrollController) {
          final String tierLabel = switch (menu.tier) {
            'tier_1' => 'Tier 1 • Siap Masak',
            'tier_2' => 'Tier 2 • Beli Tambahan',
            'tier_3' => 'Tier 3 • Beli Sehat / Warteg',
            _ => menu.isWarteg ? 'Opsi Beli / Warteg' : 'Menu Masak Sendiri',
          };

          final BadgeTone categoryTone =
              menu.isWarteg ? BadgeTone.amber : BadgeTone.primary;

          final String? sugarLevel = menu.resolvedSugarLevel;
          final BadgeTone sugarTone = switch (sugarLevel) {
            'rendah' => BadgeTone.emerald,
            'sedang' => BadgeTone.amber,
            'tinggi' => BadgeTone.rose,
            _ => BadgeTone.neutral,
          };

          return Column(
            children: <Widget>[
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: <Widget>[
                              StatusBadge(label: tierLabel, tone: categoryTone),
                              if (sugarLevel != null)
                                StatusBadge(
                                  label: NutritionCalculator.sugarLevelLabel(
                                    sugarLevel,
                                  ),
                                  tone: sugarTone,
                                  showDot: true,
                                ),
                              if (menu.sugarGrade != null &&
                                  menu.sugarGrade!.isNotEmpty)
                                StatusBadge(
                                  label: 'Grade ${menu.sugarGrade}',
                                  tone: sugarTone,
                                ),
                              if (menu.isPadangLocal)
                                const StatusBadge(
                                  label: 'Kuliner Padang',
                                  tone: BadgeTone.primary,
                                ),
                              if (menu.tag != null && menu.tag!.isNotEmpty)
                                StatusBadge(
                                  label: menu.tag!,
                                  tone: BadgeTone.neutral,
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          tooltip: 'Tutup detail menu',
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      menu.namaMenu,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      menu.estimasiHarga == 0
                          ? 'Estimasi Rp0 (masak dari stok sendiri)'
                          : 'Estimasi biaya: ${formatRupiah(menu.estimasiHarga)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: menu.estimasiHarga == 0
                            ? AppColors.emeraldText
                            : AppColors.primary,
                      ),
                    ),
                    if (menu.hasNutritionData) ...<Widget>[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Informasi Gizi & Indikator Gula (Per Porsi)',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: <Widget>[
                                if (menu.kaloriKkal != null)
                                  StatusBadge(
                                    label: '${menu.kaloriKkal} kkal',
                                    tone: BadgeTone.primary,
                                  ),
                                if (menu.proteinGram != null)
                                  StatusBadge(
                                    label:
                                        'Protein ${menu.proteinGram!.toStringAsFixed(1)} g',
                                    tone: BadgeTone.emerald,
                                  ),
                                if (menu.gulaGram != null)
                                  StatusBadge(
                                    label:
                                        'Gula ${NutritionCalculator.formatSugarWithTeaspoons(menu.gulaGram!)}',
                                    tone: sugarTone,
                                  ),
                              ],
                            ),
                            if (menu.sumberGizi != null &&
                                menu.sumberGizi!.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 8),
                              Text(
                                'Sumber: ${menu.sumberGizi}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      menu.deskripsi,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    if (menu.bahanKurang.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.amberBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.amberBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Bahan Tambahan yang Perlu Dibeli',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.amberText,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: menu.bahanKurang
                                  .map(
                                    (String slug) => StatusBadge(
                                      label: MasterSlugs.labelFor(slug),
                                      tone: BadgeTone.amber,
                                    ),
                                  )
                                  .toList(growable: false),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (menu.alatMasak.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 18),
                      const Text(
                        'Alat Masak Dibutuhkan',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: menu.alatMasak
                            .map(
                              (String slug) => StatusBadge(
                                label: MasterSlugs.labelFor(slug),
                                tone: BadgeTone.primary,
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ],
                    if (menu.bahanUtama.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 18),
                      const Text(
                        'Bahan Utama',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: menu.bahanUtama
                            .map(
                              (String slug) => StatusBadge(
                                label: MasterSlugs.labelFor(slug),
                                tone: BadgeTone.neutral,
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ],
                    if (menu.caraBuat != null &&
                        menu.caraBuat!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 18),
                      const Text(
                        'Cara Pembuatan Praktis',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          menu.caraBuat!,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ],
                    if (onLogMenu != null) ...<Widget>[
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          key: const Key('quick_log_menu_button'),
                          onPressed: () async {
                            await onLogMenu(menu);
                            if (!sheetContext.mounted) return;
                            Navigator.of(sheetContext).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '"${menu.namaMenu}" dicatat ke Log Makan hari ini.',
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add_task_rounded, size: 18),
                          label: const Text('Catat Menu Ini ke Log Makan'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      );
    },
  );
}
