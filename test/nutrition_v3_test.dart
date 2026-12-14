import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sehatyuk_mobile/core/network/api_client.dart';
import 'package:sehatyuk_mobile/core/storage/token_storage.dart';
import 'package:sehatyuk_mobile/core/utils/nutrition_utils.dart';
import 'package:sehatyuk_mobile/features/auth/services/auth_service.dart';
import 'package:sehatyuk_mobile/features/auth/state/auth_controller.dart';
import 'package:sehatyuk_mobile/features/daily_log/models/daily_log_models.dart';
import 'package:sehatyuk_mobile/features/daily_log/services/daily_log_service.dart';
import 'package:sehatyuk_mobile/features/habits/models/weekly_trend.dart';
import 'package:sehatyuk_mobile/features/profile/screens/profile_screen.dart';
import 'package:sehatyuk_mobile/features/profile/services/profile_service.dart';
import 'package:sehatyuk_mobile/features/profile/state/profile_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('BRD v3.0 NutritionCalculator (AC-02 & FR-03/06)', () {
    test('menghitung IMT Kemenkes RI, rentang BB ideal, kalori, batas gula & target air', () {
      final NutritionTargets maleCut = NutritionCalculator.calculate(
        tinggiBadanCm: 170,
        beratBadanKg: 80,
        usia: 25,
        jenisKelamin: 'pria',
        levelAktivitas: 'sedang',
        tujuanDiet: 'turun_bb',
      );

      // IMT = 80 / (1.7^2) = 27.68 -> 27.7 (> 27.0)
      expect(maleCut.imt, 27.7);
      expect(maleCut.kategoriImt, 'Kelebihan Berat Badan Tingkat Berat');
      expect(maleCut.saranTujuanDiet, 'turun_bb');
      expect(maleCut.bbIdealMinKg, 53.5);
      expect(maleCut.bbIdealMaxKg, 72.0);
      expect(maleCut.batasGulaGram, 25);
      expect(maleCut.batasGulaSdt, 6.25);
      // 80 * 35 = 2800 ml
      expect(maleCut.targetAirMl, 2800);
    });

    test('batas bawah kalori sehat 1200 kkal (wanita) dan 1500 kkal (pria) pada turun_bb', () {
      final NutritionTargets femaleCut = NutritionCalculator.calculate(
        tinggiBadanCm: 150,
        beratBadanKg: 45,
        usia: 30,
        jenisKelamin: 'wanita',
        levelAktivitas: 'ringan',
        tujuanDiet: 'turun_bb',
      );
      expect(femaleCut.targetKaloriKkal, greaterThanOrEqualTo(1200));

      final NutritionTargets maleCut = NutritionCalculator.calculate(
        tinggiBadanCm: 155,
        beratBadanKg: 50,
        usia: 35,
        jenisKelamin: 'pria',
        levelAktivitas: 'ringan',
        tujuanDiet: 'turun_bb',
      );
      expect(maleCut.targetKaloriKkal, greaterThanOrEqualTo(1500));
    });

    test('klasifikasi level gula per porsi & konversi sendok teh (1 sdt = 4 g)', () {
      expect(NutritionCalculator.resolveSugarLevel(0), 'rendah');
      expect(NutritionCalculator.resolveSugarLevel(5), 'rendah');
      expect(NutritionCalculator.resolveSugarLevel(6), 'sedang');
      expect(NutritionCalculator.resolveSugarLevel(15), 'sedang');
      expect(NutritionCalculator.resolveSugarLevel(16), 'tinggi');
      expect(
        NutritionCalculator.formatSugarWithTeaspoons(12),
        '12 g (≈ 3 sdt)',
      );
    });
  });

  group('BRD v3.0 Food Log Porsi, Kuota & Sugar Radar (FR-07/08/09)', () {
    test('porsi mengalikan kalori & gula akurat, dan menolak porsi <= 0', () async {
      final ApiClient apiClient = ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: MockClient((_) async => http.Response('{}', 404)),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );
      final DailyLogService service = DailyLogService(apiClient);
      final DailyLogRecord base = DailyLogRecord.emptyForDate('2026-12-14');

      expect(
        () => DailyLogService.validateFoodLogInput(
          menuId: null,
          namaMakanan: 'Kopi Susu',
          waktuMakan: 'minuman_camilan',
          hargaAktual: 18000,
          porsi: 0,
        ),
        throwsA(isA<DailyLogValidationException>()),
      );

      final DailyLogRecord updated = await service.addFoodLog(
        currentRecord: base,
        menuId: null,
        namaMakanan: 'Es Kopi Susu',
        waktuMakan: 'minuman_camilan',
        hargaAktual: 18000,
        porsi: 1.5,
        kaloriPerPorsi: 200,
        gulaPerPorsiGram: 16,
      );

      expect(updated.totalKalori, 300);
      expect(updated.totalGulaGram, 24.0);
      // 24 g dari batas 25 g -> 96% (>= 80%) -> status 'waspada' & Radar gula aktif!
      expect(DailyLogRecord.resolveQuotaStatus(24.0, 25.0), 'waspada');
      expect(DailyLogRecord.resolveQuotaStatus(26.0, 25.0), 'melewati_batas');

      final List<RadarCard> radar = DailyLogService.evaluateLocalRadar(
        record: updated,
        batasGulaGram: 25,
        now: DateTime(2026, 12, 14, 10, 0),
      );
      expect(
        radar.any((RadarCard c) => c.code == 'sugar_warning'),
        isTrue,
      );
    });

    testWidgets('ProfileScreen menghitung ulang IMT & batas gula 25 g saat pilih turun_bb', (
      WidgetTester tester,
    ) async {
      final TokenStorage storage = TokenStorage();
      final ApiClient apiClient = ApiClient(
        tokenStorage: storage,
        httpClient: MockClient((_) async => http.Response('{}', 404)),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );
      final AuthController authController = AuthController(
        authService: AuthService(apiClient),
        tokenStorage: storage,
      );
      final ProfileController profileController = ProfileController(
        service: ProfileService(apiClient),
        authController: authController,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ProfileScreen(controller: profileController),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('goal_turun_bb')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('goal_turun_bb')));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, 800));
      await tester.pumpAndSettle();
      expect(find.textContaining('25 g'), findsOneWidget);
    });

    testWidgets('Layar sempit 320dp bebas dari RenderFlex overflow di semua modul', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final TokenStorage storage = TokenStorage();
      final ApiClient apiClient = ApiClient(
        tokenStorage: storage,
        httpClient: MockClient((_) async => http.Response('{}', 404)),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );
      final AuthController authController = AuthController(
        authService: AuthService(apiClient),
        tokenStorage: storage,
      );
      final ProfileController profileController = ProfileController(
        service: ProfileService(apiClient),
        authController: authController,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ProfileScreen(controller: profileController),
        ),
      );
      await tester.pumpAndSettle();

      // Uji dengan IMT > 27 (teks kategori terpanjang: "Kelebihan Berat Badan Tingkat Berat")
      await tester.enterText(
        find.byKey(const Key('profile_bb_input')),
        '95',
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
