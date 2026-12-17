import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sehatyuk_mobile/core/network/api_client.dart';
import 'package:sehatyuk_mobile/core/storage/token_storage.dart';
import 'package:sehatyuk_mobile/features/meal_plan/models/meal_plan.dart';
import 'package:sehatyuk_mobile/features/meal_plan/screens/meal_plan_screen.dart';
import 'package:sehatyuk_mobile/features/meal_plan/services/meal_plan_service.dart';

const String _fullPlanJson = '''
{
  "data": {
    "target": {
      "kalori_harian": 1950,
      "batas_gula_gram": 25,
      "budget_harian": 40000
    },
    "plan": {
      "pagi": { "id": 2, "nama_menu": "Oatmeal Telur Rebus", "kalori_kkal": 320, "gula_gram": 2.0, "protein_gram": 16.0, "estimasi_harga": 8000, "sugar_grade": "B" },
      "siang": { "id": 1, "nama_menu": "Ayam Pop Tanpa Kulit", "kalori_kkal": 460, "gula_gram": 4.0, "protein_gram": 34.0, "estimasi_harga": 18000, "sugar_grade": "B" },
      "malam": { "id": 3, "nama_menu": "Soto Padang Kuah Bening", "kalori_kkal": 290, "gula_gram": 3.0, "protein_gram": 24.0, "estimasi_harga": 9000, "sugar_grade": "B" },
      "minuman_camilan": { "id": 5, "nama_menu": "Kopi Kawa Daun Tawar", "kalori_kkal": 95, "gula_gram": 5.0, "protein_gram": 2.0, "estimasi_harga": 4000, "sugar_grade": "B" }
    },
    "summary": {
      "total_kalori": 1165,
      "total_gula_gram": 14.0,
      "total_gula_sdt": 3.5,
      "total_protein_gram": 76.0,
      "total_estimasi_harga": 39000,
      "status_gula": "aman"
    }
  }
}
''';

const String _shuffleSiangJson = '''
{
  "data": {
    "plan": {
      "siang": { "id": 12, "nama_menu": "Asam Padeh Ikan Tongkol", "kalori_kkal": 410, "gula_gram": 1.0, "protein_gram": 32.0, "estimasi_harga": 15000, "sugar_grade": "A" }
    }
  }
}
''';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('FR-17 Auto Meal Plan — Service QA & Adversarial', () {
    test('menolak slot ilegal dan budget negatif, menerima budget 0', () {
      expect(
        () => MealPlanService.validateRequest(
          slot: 'tengah_malam',
          budgetHarian: 30000,
        ),
        throwsA(isA<MealPlanValidationException>()),
      );

      expect(
        () => MealPlanService.validateRequest(
          slot: 'all',
          budgetHarian: -500,
        ),
        throwsA(isA<MealPlanValidationException>()),
      );

      expect(
        () => MealPlanService.validateRequest(
          slot: 'all',
          budgetHarian: 0,
        ),
        returnsNormally,
      );
    });

    test('mengirim Bearer token & mem-parsing 4 slot serta merge shuffle per slot', () async {
      final TokenStorage storage = TokenStorage();
      await storage.writeToken('sanctum-mp-token');

      String? capturedAuth;
      Map<String, dynamic>? lastBody;

      final ApiClient apiClient = ApiClient(
        tokenStorage: storage,
        httpClient: MockClient((http.Request request) async {
          capturedAuth = request.headers['Authorization'];
          lastBody = jsonDecode(request.body) as Map<String, dynamic>;
          if (lastBody?['slot'] == 'siang') {
            return http.Response(_shuffleSiangJson, 200);
          }
          return http.Response(_fullPlanJson, 200);
        }),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );

      final MealPlanService service = MealPlanService(apiClient);
      final MealPlanResult initial = await service.generate(
        slot: 'all',
        budgetHarian: 40000,
      );

      expect(capturedAuth, 'Bearer sanctum-mp-token');
      expect(initial.plan['pagi']?.namaMenu, 'Oatmeal Telur Rebus');
      expect(initial.plan['siang']?.namaMenu, 'Ayam Pop Tanpa Kulit');
      expect(initial.summary.totalKalori, 1165);
      expect(initial.summary.statusGula, 'aman');

      final MealPlanResult shuffled = await service.generate(
        slot: 'siang',
        excludeMenuIds: const <int>[1],
        budgetHarian: 40000,
        currentPlan: initial,
      );

      expect(lastBody?['exclude_menu_ids'], const <int>[1]);
      expect(shuffled.plan['pagi']?.namaMenu, 'Oatmeal Telur Rebus');
      expect(shuffled.plan['siang']?.namaMenu, 'Asam Padeh Ikan Tongkol');
      expect(shuffled.summary.totalKalori, 1115);
    });
  });

  group('FR-17 Auto Meal Plan — Widget & 320dp Anti-Overflow Tests', () {
    testWidgets('susun menu -> shuffle siang -> catat pagi & 0 overflow di 320dp', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ApiClient apiClient = ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: MockClient((http.Request request) async {
          final Map<String, dynamic> body =
              jsonDecode(request.body) as Map<String, dynamic>;
          if (body['slot'] == 'siang') {
            return http.Response(_shuffleSiangJson, 200);
          }
          return http.Response(_fullPlanJson, 200);
        }),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );

      String? loggedSlot;
      String? loggedMenu;

      await tester.pumpWidget(
        MaterialApp(
          home: MealPlanScreen(
            service: MealPlanService(apiClient),
            defaultBudgetHarian: 40000,
            targetKaloriHarian: 1950,
            batasGulaGram: 25,
            onLogSlot: (String slot, MealPlanSlotItem item) async {
              loggedSlot = slot;
              loggedMenu = item.namaMenu;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('meal_plan_generate_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('meal_plan_generate_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('meal_plan_summary_card')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('meal_plan_shuffle_siang')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.byKey(const Key('meal_plan_shuffle_siang')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ayam Pop Tanpa Kulit'), findsOneWidget);

      await tester.tap(find.byKey(const Key('meal_plan_shuffle_siang')));
      await tester.pumpAndSettle();

      expect(find.text('Asam Padeh Ikan Tongkol'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('meal_plan_log_pagi')),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('meal_plan_log_pagi')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('meal_plan_log_pagi')));
      await tester.pumpAndSettle();

      expect(loggedSlot, 'pagi');
      expect(loggedMenu, 'Oatmeal Telur Rebus');
      expect(tester.takeException(), isNull);
    });

    testWidgets('saat 404 menampilkan error card + contoh lokal yang bisa di-shuffle', (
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
          home: MealPlanScreen(service: MealPlanService(apiClient)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('meal_plan_generate_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('meal_plan_generate_button')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('meal_plan_demo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('meal_plan_demo_button')));
      await tester.pumpAndSettle();

      expect(find.text('Contoh Lokal (TKPI)'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('meal_plan_shuffle_siang')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.byKey(const Key('meal_plan_shuffle_siang')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Ayam Pop Tanpa Kulit'), findsOneWidget);

      await tester.tap(find.byKey(const Key('meal_plan_shuffle_siang')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Asam Padeh Ikan Tongkol'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
