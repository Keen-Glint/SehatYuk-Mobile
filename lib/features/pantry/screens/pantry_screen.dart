import 'package:flutter/material.dart';

import '../../../core/widgets/state_views.dart';

class PantryScreen extends StatelessWidget {
  const PantryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyStateView(
      icon: Icons.kitchen_outlined,
      title: 'Stok Bahan & Alat Masak (3-Tier)',
      description:
          'Modul pemilihan chip Master Slug bahan & alat masak serta rekomendasi 3-Tier live API akan dihubungkan pada tahap berikutnya.',
    );
  }
}
