import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sehatyuk_mobile/core/network/api_client.dart';
import 'package:sehatyuk_mobile/core/storage/token_storage.dart';
import 'package:sehatyuk_mobile/features/auth/services/auth_service.dart';
import 'package:sehatyuk_mobile/features/auth/state/auth_controller.dart';
import 'package:sehatyuk_mobile/features/daily_log/models/daily_log_models.dart';
import 'package:sehatyuk_mobile/features/daily_log/screens/daily_log_screen.dart';
import 'package:sehatyuk_mobile/features/daily_log/services/daily_log_service.dart';
import 'package:sehatyuk_mobile/features/daily_log/state/daily_log_controller.dart';
import 'package:sehatyuk_mobile/features/habits/models/weekly_trend.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Adversarial QA: Food Log, Budget & Master Slug Validation', () {
    test('menerima harga_aktual = 0 dan menolak harga_aktual < 0', () {
      expect(
        () => DailyLogService.validateFoodLogInput(
          menuId: null,
          namaMakanan: 'Nasi Telur Stok',
          waktuMakan: 'pagi',
          hargaAktual: 0,
        ),
        returnsNormally,
      );

      expect(
        () => DailyLogService.validateFoodLogInput(
          menuId: null,
          namaMakanan: 'Nasi Telur Stok',
          waktuMakan: 'pagi',
          hargaAktual: -1000,
        ),
        throwsA(isA<DailyLogValidationException>()),
      );
    });

    test('menolak menu_id null dengan nama_makanan kosong & slug di luar master', () {
      expect(
        () => DailyLogService.validateFoodLogInput(
          menuId: null,
          namaMakanan: '   ',
          waktuMakan: 'siang',
          hargaAktual: 10000,
        ),
        throwsA(isA<DailyLogValidationException>()),
      );

      expect(
        () => DailyLogService.validateIngredientsSlugs(
          <String>['beras', 'bahan_ngawur_free_text'],
        ),
        throwsA(isA<DailyLogValidationException>()),
      );
    });

    test('batas status budget tepat Rp15.000, Rp14.999, Rp0, dan over_budget negatif', () {
      DailyLogRecord buildWithSpent(int spent) => DailyLogRecord(
            tanggal: '2026-12-14',
            airMl: 2000,
            durasiTidur: 8.0,
            aktivitasMenit: 30,
            budgetAwal: 25000,
            bahanTersedia: const <String>['beras'],
            foodLogs: <FoodLogEntry>[
              FoodLogEntry(
                id: '1',
                waktuMakan: 'siang',
                namaMakanan: 'Makan',
                hargaAktual: spent,
              ),
            ],
          );

      expect(buildWithSpent(10000).sisaAnggaran, 15000);
      expect(buildWithSpent(10000).budgetStatus, 'safe');

      expect(buildWithSpent(10001).sisaAnggaran, 14999);
      expect(buildWithSpent(10001).budgetStatus, 'survival_mode');

      expect(buildWithSpent(25000).sisaAnggaran, 0);
      expect(buildWithSpent(25000).budgetStatus, 'survival_mode');

      expect(buildWithSpent(30000).sisaAnggaran, -5000);
      expect(buildWithSpent(30000).budgetStatus, 'over_budget');
    });

    test('Radar air < 50% hanya aktif setelah pukul 15.00', () {
      const DailyLogRecord lowWaterLog = DailyLogRecord(
        tanggal: '2026-12-14',
        airMl: 500,
        durasiTidur: 8.0,
        aktivitasMenit: 20,
        budgetAwal: 25000,
        bahanTersedia: <String>[],
        foodLogs: <FoodLogEntry>[
          FoodLogEntry(
            id: '1',
            waktuMakan: 'pagi',
            namaMakanan: 'Telur Rebus',
            hargaAktual: 0,
          ),
        ],
      );

      final List<RadarCard> before15 = DailyLogService.evaluateLocalRadar(
        record: lowWaterLog,
        targetAirMl: 2000,
        targetTidurJam: 7.5,
        now: DateTime(2026, 12, 14, 14, 30),
      );
      expect(
        before15.any((RadarCard c) => c.code == 'hydration_afternoon'),
        isFalse,
      );

      final List<RadarCard> after15 = DailyLogService.evaluateLocalRadar(
        record: lowWaterLog,
        targetAirMl: 2000,
        targetTidurJam: 7.5,
        now: DateTime(2026, 12, 14, 15, 10),
      );
      expect(
        after15.any((RadarCard c) => c.code == 'hydration_afternoon'),
        isTrue,
      );
    });
  });

  group('DailyLogScreen widget tests', () {
    testWidgets('menolak harga negatif & menghitung over_budget jujur di UI', (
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
      final DailyLogController controller = DailyLogController(
        service: DailyLogService(apiClient),
        authController: authController,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DailyLogScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Uji adversarial: harga negatif wajib ditolak
      await tester.scrollUntilVisible(
        find.byKey(const Key('submit_food_log_button')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.byKey(const Key('food_name_input')),
        'Ayam Geprek',
      );
      await tester.enterText(
        find.byKey(const Key('food_price_input')),
        '-5000',
      );
      await tester.ensureVisible(find.byKey(const Key('submit_food_log_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('submit_food_log_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('food_form_error')), findsOneWidget);

      // Uji over_budget jujur: budget awal Rp25.000 - makan Rp30.000 = -Rp5.000
      await tester.enterText(
        find.byKey(const Key('food_price_input')),
        '30000',
      );
      await tester.ensureVisible(find.byKey(const Key('submit_food_log_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('submit_food_log_button')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('daily_remaining_budget')),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('-Rp5.000'), findsOneWidget);
      expect(find.text('Melewati Anggaran'), findsOneWidget);
    });
  });
}
