class SlugOption {
  const SlugOption({
    required this.slug,
    required this.label,
    this.description,
  });

  final String slug;
  final String label;
  final String? description;
}

/// Master Slug baku yang sinkron dengan Backend Laravel (`config/sehatyuk.php`).
class MasterSlugs {
  const MasterSlugs._();

  static const int survivalModeThreshold = 15000;

  static const List<SlugOption> alatMasak = <SlugOption>[
    SlugOption(
      slug: 'rice_cooker',
      label: 'Rice Cooker',
      description: 'Bisa menanak nasi, mengukus, dan memasak lauk sederhana.',
    ),
    SlugOption(
      slug: 'teko_listrik',
      label: 'Teko Listrik',
      description: 'Cocok untuk air panas, mie kuah, dan olahan rebus cepat.',
    ),
    SlugOption(
      slug: 'kompor',
      label: 'Kompor',
      description: 'Memasak fleksibel untuk merebus, menumis, dan aneka lauk.',
    ),
    SlugOption(
      slug: 'wajan',
      label: 'Wajan',
      description: 'Untuk menumis bumbu, menggoreng telur/tempe, dan olahan kering.',
    ),
    SlugOption(
      slug: 'kulkas',
      label: 'Kulkas',
      description: 'Menyimpan bahan segar seperti sayur hijau, tahu, dan ayam lebih awet.',
    ),
    SlugOption(
      slug: 'tanpa_alat',
      label: 'Tanpa Alat Masak',
      description: 'Langsung arahkan ke opsi terpaksa beli / warteg sesuai sisa anggaran.',
    ),
  ];

  static const List<SlugOption> bahanUtama = <SlugOption>[
    SlugOption(slug: 'beras', label: 'Beras'),
    SlugOption(slug: 'telur', label: 'Telur'),
    SlugOption(slug: 'mie_instan', label: 'Mie Instan'),
    SlugOption(slug: 'tempe', label: 'Tempe'),
    SlugOption(slug: 'tahu', label: 'Tahu'),
    SlugOption(slug: 'sarden', label: 'Sarden'),
    SlugOption(slug: 'sayur_hijau', label: 'Sayur Hijau'),
    SlugOption(slug: 'ayam', label: 'Ayam'),
    SlugOption(slug: 'bawang', label: 'Bawang'),
    SlugOption(slug: 'kecap', label: 'Kecap'),
    SlugOption(slug: 'susu', label: 'Susu'),
  ];

  static final Map<String, String> _labelMap = <String, String>{
    for (final SlugOption item in alatMasak) item.slug: item.label,
    for (final SlugOption item in bahanUtama) item.slug: item.label,
  };

  static String labelFor(String slug) {
    return _labelMap[slug] ?? slug.replaceAll('_', ' ');
  }
}
