import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_badge.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onNavigateTab,
  });

  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const StatusBadge(
                  label: 'Hemat & Sehat Anak Kos',
                  tone: BadgeTone.amber,
                  showDot: true,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Masak dari Stok & Alat Dulu, Baru Beli Sesuai Sisa Budget',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'SehatYuk membantu menyaring menu dari bahan dan alat yang sudah ada di kamar, memantau sisa anggaran harian, dan menjaga ritme minum, tidur, serta makan.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => onNavigateTab(1),
                        child: const Text('Cek Stok & Alat'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => onNavigateTab(2),
                        child: const Text('Masak vs Beli'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Status Anggaran Harian',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        const _BudgetStatusTile(
          label: 'Aman',
          range: '≥ Rp15.000',
          description:
              'Rekomendasi 3-tier tampil lengkap mulai dari Siap Masak, Beli Tambahan Ringan, hingga opsi Warteg.',
          tone: BadgeTone.emerald,
        ),
        const SizedBox(height: 10),
        const _BudgetStatusTile(
          label: 'Mode Tanggal Tua',
          range: 'Rp0 – Rp14.999',
          description:
              'Aktif otomatis menyorot menu stok Rp0 dan pilihan warteg ramah kantong di bawah Rp15.000 secara suportif.',
          tone: BadgeTone.amber,
        ),
        const SizedBox(height: 10),
        const _BudgetStatusTile(
          label: 'Melewati Anggaran',
          range: '< Rp0',
          description:
              'Menampilkan selisih secara transparan tanpa memaksa angka jadi nol serta memprioritaskan olahan stok Rp0.',
          tone: BadgeTone.rose,
        ),
      ],
    );
  }
}

class _BudgetStatusTile extends StatelessWidget {
  const _BudgetStatusTile({
    required this.label,
    required this.range,
    required this.description,
    required this.tone,
  });

  final String label;
  final String range;
  final String description;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, Color titleColor) = switch (tone) {
      BadgeTone.emerald => (
          AppColors.emeraldBg,
          AppColors.emeraldBorder,
          AppColors.emeraldText,
        ),
      BadgeTone.amber => (
          AppColors.amberBg,
          AppColors.amberBorder,
          AppColors.amberText,
        ),
      BadgeTone.rose => (
          AppColors.roseBg,
          AppColors.roseBorder,
          AppColors.roseText,
        ),
      _ => (AppColors.surface, AppColors.border, AppColors.textPrimary),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              StatusBadge(label: label, tone: tone),
              const Spacer(),
              Text(
                range,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: TextStyle(
              fontSize: 13,
              color: titleColor,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
