class ArticleItem {
  const ArticleItem({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.isiKonten,
    required this.sumber,
    required this.urlSumber,
    this.createdAt,
  });

  final int id;
  final String judul;
  final String kategori;
  final String isiKonten;
  final String sumber;
  final String urlSumber;
  final String? createdAt;

  factory ArticleItem.fromJson(Map<String, dynamic> json) {
    final Object? rawId = json['id'];
    final int parsedId = rawId is int
        ? rawId
        : (rawId is num ? rawId.toInt() : int.tryParse('$rawId') ?? 0);

    return ArticleItem(
      id: parsedId,
      judul: (json['judul'] as String?)?.trim() ?? '',
      kategori: (json['kategori'] as String?)?.trim() ?? 'Umum',
      isiKonten: (json['isi_konten'] as String?)?.trim() ?? '',
      sumber: (json['sumber'] as String?)?.trim() ?? '',
      urlSumber: (json['url_sumber'] as String?)?.trim() ?? '',
      createdAt: (json['created_at'] as String?)?.trim(),
    );
  }
}
