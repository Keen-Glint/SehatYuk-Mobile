import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/master_slugs.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_motion.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/vision_analysis.dart';
import '../services/vision_service.dart';

class PickedMealImage {
  const PickedMealImage({
    required this.bytes,
    required this.filename,
  });

  final Uint8List bytes;
  final String filename;
}

typedef MealImagePickerCallback = Future<PickedMealImage?> Function(
  ImageSource source,
);

typedef LogAnalyzedMealCallback = Future<void> Function({
  required String namaMakanan,
  required String waktuMakan,
  required double porsi,
  required int kaloriAktual,
  required double gulaAktualGram,
  required double proteinAktualGram,
});

class SnapMealScreen extends StatefulWidget {
  const SnapMealScreen({
    super.key,
    required this.service,
    this.onLogAnalyzedMeal,
    this.onPickImage,
  });

  final VisionService service;
  final LogAnalyzedMealCallback? onLogAnalyzedMeal;
  final MealImagePickerCallback? onPickImage;

  @override
  State<SnapMealScreen> createState() => _SnapMealScreenState();
}

class _SnapMealScreenState extends State<SnapMealScreen> {
  final ImagePicker _imagePicker = ImagePicker();

  String _mode = 'plate';
  String _waktuMakan = 'siang';
  double _porsi = 1.0;

  PickedMealImage? _selectedImage;
  VisionAnalysisResult? _result;
  bool _isAnalyzing = false;
  bool _isLogging = false;
  String? _errorMessage;
  bool _canOfferDemoPreview = false;

  static const List<double> _portionOptions = <double>[0.5, 1.0, 1.5, 2.0];

  Future<void> _pickImage(ImageSource source) async {
    setState(() {
      _errorMessage = null;
      _canOfferDemoPreview = false;
    });

    try {
      PickedMealImage? picked;
      if (widget.onPickImage != null) {
        picked = await widget.onPickImage!(source);
      } else {
        final XFile? file = await _imagePicker.pickImage(
          source: source,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 82,
        );
        if (file != null) {
          final Uint8List bytes = await file.readAsBytes();
          final String safeName =
              file.name.trim().isNotEmpty ? file.name.trim() : 'meal_photo.jpg';
          picked = PickedMealImage(bytes: bytes, filename: safeName);
        }
      }

      if (!mounted || picked == null) return;

      setState(() {
        _selectedImage = picked;
        _result = null;
        _porsi = 1.0;
        _errorMessage = null;
        _canOfferDemoPreview = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Gagal membuka ${source == ImageSource.camera ? 'kamera' : 'galeri'}: $error';
      });
    }
  }

  Future<void> _analyzeSelectedImage() async {
    final PickedMealImage? image = _selectedImage;
    if (image == null) {
      setState(() {
        _errorMessage = 'Ambil foto dari kamera atau pilih dari galeri dulu.';
        _canOfferDemoPreview = false;
      });
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
      _canOfferDemoPreview = false;
    });

    try {
      final VisionAnalysisResult analysis = await widget.service.analyzeMeal(
        imageBytes: image.bytes,
        filename: image.filename,
        mode: _mode,
        waktuMakan: _waktuMakan,
      );
      if (!mounted) return;
      setState(() {
        _result = analysis;
        _porsi = 1.0;
        _isAnalyzing = false;
      });
    } on VisionValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isAnalyzing = false;
        _canOfferDemoPreview = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      final bool isEndpointNotReady =
          error.statusCode == 404 || error.statusCode == null;
      setState(() {
        _errorMessage = isEndpointNotReady
            ? 'Endpoint analisis foto (/api/v1/vision/analyze-meal) belum terjangkau di server. Pastikan backend v4.0 aktif lalu coba lagi.'
            : error.message;
        _canOfferDemoPreview = isEndpointNotReady;
        _isAnalyzing = false;
      });
    }
  }

  void _showDemoPreview() {
    setState(() {
      _result = VisionService.demoPreview(mode: _mode);
      _porsi = 1.0;
      _errorMessage = null;
      _canOfferDemoPreview = false;
    });
  }

  Future<void> _handleLogMeal() async {
    final VisionAnalysisResult? result = _result;
    final LogAnalyzedMealCallback? callback = widget.onLogAnalyzedMeal;
    if (result == null || callback == null || _isLogging) return;

    setState(() => _isLogging = true);
    try {
      final int kaloriAktual = (result.totals.kaloriKkal * _porsi).round();
      final double gulaAktual = double.parse(
        (result.totals.gulaGram * _porsi).toStringAsFixed(1),
      );
      final double proteinAktual = double.parse(
        (result.totals.proteinGram * _porsi).toStringAsFixed(1),
      );

      await callback(
        namaMakanan: result.buildSummaryMealName(),
        waktuMakan: _waktuMakan,
        porsi: _porsi,
        kaloriAktual: kaloriAktual,
        gulaAktualGram: gulaAktual,
        proteinAktualGram: proteinAktual,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${result.buildSummaryMealName()} ($kaloriAktual kkal) dicatat ke log hari ini.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencatat ke log: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLogging = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Snap & Cek Gizi'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: <Widget>[
          _buildHeaderCard(),
          const SizedBox(height: 12),
          _buildModeAndMealTimeCard(),
          const SizedBox(height: 12),
          _buildCaptureCard(),
          if (_isAnalyzing) ...<Widget>[
            const SizedBox(height: 16),
            _buildLoadingCard(),
          ],
          if (_errorMessage != null && !_isAnalyzing) ...<Widget>[
            const SizedBox(height: 14),
            _buildErrorCard(),
          ],
          if (_result != null && !_isAnalyzing) ...<Widget>[
            const SizedBox(height: 16),
            StaggeredFadeSlide(index: 0, child: _buildResultSection(_result!)),
          ],
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          StatusBadge(
            label: 'AI Vision + Grounding TKPI Kemenkes RI',
            tone: BadgeTone.primary,
          ),
          SizedBox(height: 10),
          Text(
            'Foto Piring atau Label Kemasan',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Cek estimasi kalori, gula (g & sdt), keseimbangan Isi Piringku, serta kecocokannya dengan sisa kuota dietmu hari ini.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeAndMealTimeCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            '1. Pilih Mode Foto',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _buildToggleChip(
                key: const Key('vision_mode_plate'),
                label: 'Foto Piring / Makanan',
                icon: Icons.restaurant_rounded,
                selected: _mode == 'plate',
                onTap: () => setState(() {
                  _mode = 'plate';
                  _result = null;
                }),
              ),
              _buildToggleChip(
                key: const Key('vision_mode_label'),
                label: 'Label Gizi Kemasan',
                icon: Icons.receipt_long_rounded,
                selected: _mode == 'nutrition_label',
                onTap: () => setState(() {
                  _mode = 'nutrition_label';
                  _result = null;
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            '2. Waktu Makan (opsional)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: MasterSlugs.mealTimeSlugs.map((String slug) {
              return _buildToggleChip(
                label: MasterSlugs.mealTimeLabel(slug),
                selected: _waktuMakan == slug,
                onTap: () => setState(() => _waktuMakan = slug),
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _buildCaptureCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (_selectedImage != null) ...<Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 200,
                color: AppColors.surfaceMuted,
                child: Image.memory(
                  _selectedImage!.bytes,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (_, _, _) => const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.image_rounded,
                          size: 36,
                          color: AppColors.primary,
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Foto siap dianalisis',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'File: ${_selectedImage!.filename}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ] else ...<Widget>[
            Container(
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: <Widget>[
                  const Icon(
                    Icons.camera_alt_outlined,
                    size: 36,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _mode == 'plate'
                        ? 'Belum ada foto piring dipilih'
                        : 'Belum ada foto tabel Informasi Nilai Gizi',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Format JPG, PNG, atau WEBP (maks. 5 MB). Pastikan pencahayaan cukup terang.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              OutlinedButton.icon(
                key: const Key('vision_pick_camera_button'),
                onPressed: _isAnalyzing
                    ? null
                    : () => _pickImage(ImageSource.camera),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(124, 44),
                ),
                icon: const Icon(Icons.camera_alt_rounded, size: 18),
                label: const Text('Kamera'),
              ),
              OutlinedButton.icon(
                key: const Key('vision_pick_gallery_button'),
                onPressed: _isAnalyzing
                    ? null
                    : () => _pickImage(ImageSource.gallery),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(124, 44),
                ),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Galeri'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            key: const Key('vision_analyze_button'),
            onPressed: (_selectedImage == null || _isAnalyzing)
                ? null
                : _analyzeSelectedImage,
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(
              _isAnalyzing ? 'Menganalisis Foto...' : 'Analisis Gizi Sekarang',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: <Widget>[
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          SizedBox(height: 12),
          Text(
            'Menganalisis foto & mencocokkan referensi TKPI Kemenkes RI...',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      key: const Key('vision_error_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.roseBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.roseBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.roseText,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _errorMessage ?? 'Analisis gagal.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              if (_selectedImage != null)
                OutlinedButton(
                  key: const Key('vision_retry_button'),
                  onPressed: _analyzeSelectedImage,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(110, 44),
                  ),
                  child: const Text('Coba Lagi'),
                ),
              if (_canOfferDemoPreview)
                ElevatedButton(
                  key: const Key('vision_demo_preview_button'),
                  onPressed: _showDemoPreview,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(160, 44),
                  ),
                  child: const Text('Lihat Contoh Output'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultSection(VisionAnalysisResult result) {
    final BadgeTone fitTone = switch (result.dietFit.status) {
      'cocok' => BadgeTone.emerald,
      'melebihi_batas' => BadgeTone.rose,
      _ => BadgeTone.amber,
    };

    final BadgeTone gradeTone = switch (result.totals.sugarGrade) {
      'A' || 'B' => BadgeTone.emerald,
      'C' => BadgeTone.amber,
      _ => BadgeTone.rose,
    };

    final int scaledKalori = (result.totals.kaloriKkal * _porsi).round();
    final double scaledGula = double.parse(
      (result.totals.gulaGram * _porsi).toStringAsFixed(1),
    );
    final double scaledSdt = double.parse((scaledGula / 4.0).toStringAsFixed(1));
    final double scaledProtein = double.parse(
      (result.totals.proteinGram * _porsi).toStringAsFixed(1),
    );
    final double scaledSerat = double.parse(
      (result.totals.seratGram * _porsi).toStringAsFixed(1),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Kartu Status Kecocokan & Ringkasan Gizi
        Container(
          key: const Key('vision_result_card'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  StatusBadge(
                    label: result.dietFit.label,
                    tone: fitTone,
                    showDot: true,
                  ),
                  StatusBadge(
                    label: 'Grade ${result.totals.sugarGrade}',
                    tone: gradeTone,
                  ),
                  if (result.isDemoPreview)
                    const StatusBadge(
                      label: 'Contoh Lokal',
                      tone: BadgeTone.neutral,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _metricTile('Kalori', '$scaledKalori kkal'),
                  _metricTile('Gula', '${scaledGula.toStringAsFixed(1)} g ($scaledSdt sdt)'),
                  _metricTile('Protein', '${scaledProtein.toStringAsFixed(1)} g'),
                  _metricTile('Serat', '${scaledSerat.toStringAsFixed(1)} g'),
                ],
              ),
              if (result.dietFit.alasan.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  result.dietFit.alasan,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ],
              if (result.dietFit.saranPenyesuaian.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primaryBorder),
                  ),
                  child: Text(
                    'Saran: ${result.dietFit.saranPenyesuaian}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
              if (result.dietFit.sisaKaloriSetelah != null ||
                  result.dietFit.sisaGulaSetelah != null) ...<Widget>[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: <Widget>[
                    if (result.dietFit.sisaKaloriSetelah != null)
                      StatusBadge(
                        label:
                            'Sisa kalori: ${result.dietFit.sisaKaloriSetelah} kkal',
                        tone: result.dietFit.sisaKaloriSetelah! < 0
                            ? BadgeTone.rose
                            : BadgeTone.neutral,
                      ),
                    if (result.dietFit.sisaGulaSetelah != null)
                      StatusBadge(
                        label:
                            'Sisa gula: ${result.dietFit.sisaGulaSetelah!.toStringAsFixed(1)} g',
                        tone: result.dietFit.sisaGulaSetelah! < 0
                            ? BadgeTone.rose
                            : BadgeTone.neutral,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),

        // Checklist Isi Piringku Kemenkes RI
        if (result.isiPiringku != null) ...<Widget>[
          const SizedBox(height: 12),
          _buildIsiPiringkuCard(result.isiPiringku!),
        ],

        // Daftar Item Terdeteksi
        if (result.detectedItems.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Item Terdeteksi',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ...result.detectedItems.map((VisionDetectedItem item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            item.nama,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.estimasiPorsi} • ${item.kaloriKkal} kkal • Gula ${item.gulaGram.toStringAsFixed(1)} g • Protein ${item.proteinGram.toStringAsFixed(1)} g',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Sumber: ${item.sumberGizi}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],

        // Pengali Porsi & Tombol 1-Klik Catat
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'Sesuaikan Porsi Sebelum Mencatat',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _portionOptions.map((double mult) {
                  final String label = mult == 1.0
                      ? '1x (Standar)'
                      : '${mult % 1 == 0 ? mult.toInt() : mult}x';
                  return _buildToggleChip(
                    key: Key('vision_portion_$mult'),
                    label: label,
                    selected: _porsi == mult,
                    onTap: () => setState(() => _porsi = mult),
                  );
                }).toList(growable: false),
              ),
              if (widget.onLogAnalyzedMeal != null) ...<Widget>[
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  key: const Key('vision_log_meal_button'),
                  onPressed: _isLogging ? null : _handleLogMeal,
                  icon: const Icon(Icons.add_task_rounded, size: 18),
                  label: Text(
                    _isLogging
                        ? 'Menyimpan ke Log...'
                        : 'Catat ke Log Hari Ini ($scaledKalori kkal)',
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                result.disclaimer,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIsiPiringkuCard(VisionIsiPiringku isi) {
    return Container(
      key: const Key('vision_isi_piringku_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Keseimbangan "Isi Piringku" (Kemenkes RI)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _piringChip('Karbohidrat', isi.karbohidratOk),
              _piringChip('Protein', isi.proteinOk),
              _piringChip('Sayur', isi.sayurOk),
              _piringChip('Buah', isi.buahOk),
            ],
          ),
          if (isi.catatan.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              isi.catatan,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _piringChip(String label, bool ok) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ok ? AppColors.emeraldBg : AppColors.amberBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: ok ? AppColors.emeraldBorder : AppColors.amberBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 15,
            color: ok ? AppColors.emeraldText : AppColors.amberText,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ok ? AppColors.emeraldText : AppColors.amberText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleChip({
    Key? key,
    required String label,
    IconData? icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(
                  icon,
                  size: 16,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
