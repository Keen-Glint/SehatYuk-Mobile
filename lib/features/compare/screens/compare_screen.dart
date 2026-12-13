import 'package:flutter/material.dart';

import '../../../core/widgets/state_views.dart';

class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyStateView(
      icon: Icons.restaurant_menu_outlined,
      title: 'Katalog Masak vs Beli',
      description:
          'Daftar 120 menu masak dan warteg dari API Laravel beserta filter dan detail cara buat akan dihubungkan pada tahap berikutnya.',
    );
  }
}
