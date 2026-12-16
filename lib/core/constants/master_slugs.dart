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

/// Master Slug baku BRD v3.0 (sinkron Web, API, Seeder & Mobile)
/// disertai pemetaan label slug v2.2 agar kompatibel dengan data API v2.2 yang sedang live.
class MasterSlugs {
  const MasterSlugs._();

  static const int survivalModeThreshold = 15000;
  static const double gramsPerTeaspoon = 4.0;

  static const List<SlugOption> alatMasak = <SlugOption>[
    SlugOption(
      slug: 'rice_cooker',
      label: 'Rice Cooker',
      description: 'Menanak nasi merah/putih, mengukus sayur, dan olahan praktis.',
    ),
    SlugOption(
      slug: 'teko_listrik',
      label: 'Teko Listrik',
      description: 'Cocok untuk air panas, oat hangat, dan telur rebus cepat.',
    ),
    SlugOption(
      slug: 'kompor',
      label: 'Kompor',
      description: 'Memasak fleksibel untuk merebus, mengukus, dan menumis rendah minyak.',
    ),
    SlugOption(
      slug: 'wajan',
      label: 'Wajan',
      description: 'Menumis dada ayam, tahu, tempe, dan sayur hijau dengan minyak terukur.',
    ),
    SlugOption(
      slug: 'blender',
      label: 'Blender',
      description: 'Membuat smoothie buah segar, oat shake, atau jus tanpa gula tambahan.',
    ),
    SlugOption(
      slug: 'kulkas',
      label: 'Kulkas',
      description: 'Menyimpan bahan segar seperti dada ayam, sayur, dan susu rendah lemak.',
    ),
    SlugOption(
      slug: 'tanpa_alat',
      label: 'Tanpa Alat Masak',
      description: 'Langsung arahkan ke opsi beli makanan sehat terukur sesuai budget.',
    ),
  ];

  static const List<SlugOption> bahanUtama = <SlugOption>[
    SlugOption(slug: 'dada_ayam', label: 'Dada Ayam'),
    SlugOption(slug: 'ikan', label: 'Ikan'),
    SlugOption(slug: 'telur', label: 'Telur'),
    SlugOption(slug: 'tempe', label: 'Tempe'),
    SlugOption(slug: 'tahu', label: 'Tahu'),
    SlugOption(slug: 'sayur_hijau', label: 'Sayur Hijau'),
    SlugOption(slug: 'buah_segar', label: 'Buah Segar'),
    SlugOption(slug: 'oat_gandum', label: 'Oat / Gandum'),
    SlugOption(slug: 'beras_merah', label: 'Beras Merah'),
    SlugOption(slug: 'beras_putih', label: 'Beras Putih'),
    SlugOption(slug: 'kentang_ubi', label: 'Kentang / Ubi'),
    SlugOption(slug: 'susu_rendah_lemak', label: 'Susu Rendah Lemak'),
    SlugOption(slug: 'bawang_rempah', label: 'Bawang & Rempah'),
  ];

  static const List<SlugOption> tujuanDiet = <SlugOption>[
    SlugOption(
      slug: 'turun_bb',
      label: 'Turun BB Sehat',
      description: 'Defisit kalori terukur & batas gula optimal maks 25 g/hari.',
    ),
    SlugOption(
      slug: 'jaga_bb',
      label: 'Jaga BB Ideal',
      description: 'Maintenance sesuai TDEE & kontrol gula maks 36–50 g/hari.',
    ),
    SlugOption(
      slug: 'naik_bb',
      label: 'Naik BB Sehat',
      description: 'Surplus bersih tinggi protein & gula tetap terkontrol.',
    ),
  ];

  static const List<SlugOption> levelAktivitas = <SlugOption>[
    SlugOption(
      slug: 'ringan',
      label: 'Ringan',
      description: 'Mayoritas duduk / kuliah / kerja meja (faktor 1,2).',
    ),
    SlugOption(
      slug: 'sedang',
      label: 'Sedang',
      description: 'Olahraga ringan 1–3x seminggu / banyak jalan (faktor 1,375).',
    ),
    SlugOption(
      slug: 'aktif',
      label: 'Aktif',
      description: 'Olahraga rutin 4–5x seminggu / aktivitas fisik tinggi (faktor 1,55).',
    ),
  ];

  static const List<SlugOption> waktuMakan = <SlugOption>[
    SlugOption(slug: 'pagi', label: 'Pagi'),
    SlugOption(slug: 'siang', label: 'Siang'),
    SlugOption(slug: 'malam', label: 'Malam'),
    SlugOption(slug: 'minuman_camilan', label: 'Minuman / Camilan'),
  ];

  static final List<String> mealTimeSlugs = waktuMakan
      .map((SlugOption item) => item.slug)
      .toList(growable: false);

  static String mealTimeLabel(String slug) => labelFor(slug);

  /// Pemetaan slug lama v2.2 agar tetap ramah dibaca saat menerima data dari API v2.2.
  static const Map<String, String> _legacyLabels = <String, String>{
    'beras': 'Beras',
    'mie_instan': 'Mie Instan',
    'sarden': 'Sarden',
    'ayam': 'Ayam',
    'bawang': 'Bawang',
    'kecap': 'Kecap',
    'susu': 'Susu',
  };

  static final Set<String> validIngredientSlugs = <String>{
    ...bahanUtama.map((SlugOption item) => item.slug),
    ..._legacyLabels.keys,
  };

  static final Set<String> validToolSlugs = <String>{
    ...alatMasak.map((SlugOption item) => item.slug),
  };

  static final Map<String, String> _labelMap = <String, String>{
    ..._legacyLabels,
    for (final SlugOption item in alatMasak) item.slug: item.label,
    for (final SlugOption item in bahanUtama) item.slug: item.label,
    for (final SlugOption item in tujuanDiet) item.slug: item.label,
    for (final SlugOption item in levelAktivitas) item.slug: item.label,
    for (final SlugOption item in waktuMakan) item.slug: item.label,
  };

  static String labelFor(String slug) {
    return _labelMap[slug] ?? slug.replaceAll('_', ' ');
  }
}
