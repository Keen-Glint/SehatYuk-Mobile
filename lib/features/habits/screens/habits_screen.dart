import 'package:flutter/material.dart';

import '../../../core/widgets/state_views.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyStateView(
      icon: Icons.favorite_outline_rounded,
      title: 'Kebiasaan Sehat & Artikel',
      description:
          'Ringkasan kebiasaan harian, artikel edukasi bersumber resmi, dan pantauan tren mingguan akan dihubungkan pada tahap berikutnya.',
    );
  }
}
