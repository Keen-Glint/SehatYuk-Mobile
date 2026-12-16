import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sehatyuk_mobile/core/network/api_client.dart';
import 'package:sehatyuk_mobile/core/storage/token_storage.dart';
import 'package:sehatyuk_mobile/features/vision/models/vision_analysis.dart';
import 'package:sehatyuk_mobile/features/vision/screens/snap_meal_screen.dart';
import 'package:sehatyuk_mobile/features/vision/services/vision_service.dart';

const String _sampleVisionResponseJson = '''
{
  "data": {
    "mode": "plate",
    "detected_items": [
      {
        "nama": "Nasi Putih",
        "estimasi_porsi": "1,5 centong (~150g)",
        "kalori_kkal": 195,
        "gula_gram": 0.2,
        "protein_gram": 4.0,
        "serat_gram": 0.5,
        "sumber_gizi": "TKPI Kemenkes RI"
      },
      {
        "nama": "Ayam Gulai Padang",
        "estimasi_porsi": "1 potong sedang",
        "kalori_kkal": 425,
        "gula_gram": 4.3,
        "protein_gram": 24.0,
        "serat_gram": 3.5,
        "sumber_gizi": "TKPI Kemenkes RI"
      }
    ],
    "totals": {
      "kalori_kkal": 620,
      "gula_gram": 4.5,
      "gula_sdt": 1.1,
      "protein_gram": 28.0,
      "serat_gram": 4.0,
      "level_gula": "rendah",
      "sugar_grade": "B"
    },
    "diet_fit": {
      "status": "perlu_penyesuaian",
      "label": "Boleh dengan Penyesuaian",
      "alasan": "Cukup tinggi santan dan menghabiskan 38% target kalori harianmu.",
      "saran_penyesuaian": "Kurangi nasi menjadi setengah porsi dan hindari siraman kuah gulai.",
      "sisa_kalori_setelah": 910,
      "sisa_gula_setelah": 18.5
    },
    "isi_piringku": {
      "karbohidrat_ok": true,
      "protein_ok": true,
      "sayur_ok": false,
      "buah_ok": false,
      "catatan": "Tambahkan 1 porsi sayur hijau/lalapan agar sesuai pedoman Isi Piringku Kemenkes RI."
    },
    "disclaimer": "Estimasi visual berbasis referensi TKPI Kemenkes RI (non-diagnostik). Sesuaikan porsi sebelum mencatat."
  }
}
''';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('FR-15 Snap & Cek Gizi — VisionService QA & Adversarial', () {
    test('menolak file kosong, ukuran > 5MB, ekstensi ilegal, mode/slug ilegal', () {
      expect(
        () => VisionService.validateUpload(
          imageBytes: const <int>[],
          filename: 'piring.jpg',
          mode: 'plate',
        ),
        throwsA(isA<VisionValidationException>()),
      );

      expect(
        () => VisionService.validateUpload(
          imageBytes: Uint8List(VisionService.maxImageBytes + 1),
          filename: 'piring.jpg',
          mode: 'plate',
        ),
        throwsA(isA<VisionValidationException>()),
      );

      expect(
        () => VisionService.validateUpload(
          imageBytes: <int>[1, 2, 3],
          filename: 'dokumen.pdf',
          mode: 'plate',
        ),
        throwsA(isA<VisionValidationException>()),
      );

      expect(
        () => VisionService.validateUpload(
          imageBytes: <int>[1, 2, 3],
          filename: 'piring.png',
          mode: 'invalid_mode',
        ),
        throwsA(isA<VisionValidationException>()),
      );

      expect(
        () => VisionService.validateUpload(
          imageBytes: <int>[1, 2, 3],
          filename: 'piring.webp',
          mode: 'plate',
          waktuMakan: 'ngemil_malam',
        ),
        throwsA(isA<VisionValidationException>()),
      );
    });

    test('mengirim multipart dengan Bearer token & mem-parsing kontrak JSON v4.0', () async {
      final TokenStorage storage = TokenStorage();
      await storage.writeToken('sanctum-token-123');

      String? capturedAuth;
      String? capturedPath;

      final ApiClient apiClient = ApiClient(
        tokenStorage: storage,
        httpClient: MockClient((http.Request request) async {
          capturedAuth = request.headers['Authorization'];
          capturedPath = request.url.path;
          return http.Response(_sampleVisionResponseJson, 200);
        }),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );

      final VisionService service = VisionService(apiClient);
      final VisionAnalysisResult result = await service.analyzeMeal(
        imageBytes: <int>[0xFF, 0xD8, 0xFF, 0xE0],
        filename: 'nasi_padang.jpg',
        mode: 'plate',
        waktuMakan: 'siang',
      );

      expect(capturedAuth, 'Bearer sanctum-token-123');
      expect(capturedPath, '/api/v1/vision/analyze-meal');
      expect(result.detectedItems.length, 2);
      expect(result.totals.kaloriKkal, 620);
      expect(result.totals.sugarGrade, 'B');
      expect(result.dietFit.status, 'perlu_penyesuaian');
      expect(result.isiPiringku?.sayurOk, isFalse);
      expect(result.buildSummaryMealName(), 'Nasi Putih + Ayam Gulai Padang');
    });
  });

  group('FR-15 Snap & Cek Gizi — Widget & 320dp Anti-Overflow Tests', () {
    testWidgets('alur pilih foto -> analisis -> ubah porsi 0.5x -> catat log & 0 overflow di 320dp', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ApiClient apiClient = ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: MockClient(
          (_) async => http.Response(_sampleVisionResponseJson, 200),
        ),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );

      int? loggedKalori;
      double? loggedPorsi;
      String? loggedNama;

      await tester.pumpWidget(
        MaterialApp(
          home: SnapMealScreen(
            service: VisionService(apiClient),
            onPickImage: (ImageSource _) async => PickedMealImage(
              bytes: Uint8List.fromList(utf8.encode('fake-jpg-bytes')),
              filename: 'piring_padang.jpg',
            ),
            onLogAnalyzedMeal: ({
              required String namaMakanan,
              required String waktuMakan,
              required double porsi,
              required int kaloriAktual,
              required double gulaAktualGram,
              required double proteinAktualGram,
            }) async {
              loggedNama = namaMakanan;
              loggedPorsi = porsi;
              loggedKalori = kaloriAktual;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('vision_pick_gallery_button')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.byKey(const Key('vision_pick_gallery_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vision_pick_gallery_button')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('vision_analyze_button')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('vision_analyze_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vision_analyze_button')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('vision_result_card')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('vision_result_card')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('vision_isi_piringku_card')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('vision_isi_piringku_card')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('vision_portion_0.5')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vision_portion_0.5')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('vision_log_meal_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vision_log_meal_button')));
      await tester.pumpAndSettle();

      expect(loggedNama, 'Nasi Putih + Ayam Gulai Padang');
      expect(loggedPorsi, 0.5);
      expect(loggedKalori, 310);
      expect(tester.takeException(), isNull);
    });

    testWidgets('saat endpoint 404 menampilkan error card + retry + contoh output transparan', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ApiClient apiClient = ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: MockClient((_) async => http.Response('{}', 404)),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SnapMealScreen(
            service: VisionService(apiClient),
            onPickImage: (ImageSource _) async => PickedMealImage(
              bytes: Uint8List.fromList(utf8.encode('fake-jpg-bytes')),
              filename: 'piring.jpg',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('vision_pick_camera_button')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.byKey(const Key('vision_pick_camera_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vision_pick_camera_button')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('vision_analyze_button')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('vision_analyze_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vision_analyze_button')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('vision_error_card')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('vision_error_card')), findsOneWidget);
      expect(find.byKey(const Key('vision_retry_button')), findsOneWidget);
      expect(find.byKey(const Key('vision_demo_preview_button')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('vision_demo_preview_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vision_demo_preview_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vision_result_card')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
