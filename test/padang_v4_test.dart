import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sehatyuk_mobile/core/network/api_client.dart';
import 'package:sehatyuk_mobile/core/storage/token_storage.dart';
import 'package:sehatyuk_mobile/features/compare/models/menu_item.dart';
import 'package:sehatyuk_mobile/features/padang_swap/screens/padang_swap_screen.dart';
import 'package:sehatyuk_mobile/features/padang_swap/services/padang_swap_service.dart';
import 'package:sehatyuk_mobile/features/sugar_label/models/sugar_label_result.dart';
import 'package:sehatyuk_mobile/features/sugar_label/screens/sugar_label_screen.dart';
import 'package:sehatyuk_mobile/features/sugar_label/services/sugar_label_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('SehatYuk Padang v4.0 — SugarLabelService QA & Adversarial', () {
    test('menolak nama kosong, gula negatif, dan jumlah_sajian <= 0', () {
      expect(
        () => SugarLabelService.validate(
          namaProduk: '  ',
          gulaPerSajianGram: 10,
          jumlahSajian: 1,
          kaloriPerSajian: 50,
        ),
        throwsA(isA<SugarLabelValidationException>()),
      );

      expect(
        () => SugarLabelService.validate(
          namaProduk: 'Teh Botol',
          gulaPerSajianGram: -2,
          jumlahSajian: 1,
          kaloriPerSajian: 50,
        ),
        throwsA(isA<SugarLabelValidationException>()),
      );

      expect(
        () => SugarLabelService.validate(
          namaProduk: 'Teh Botol',
          gulaPerSajianGram: 12,
          jumlahSajian: 0,
          kaloriPerSajian: 60,
        ),
        throwsA(isA<SugarLabelValidationException>()),
      );
    });

    test('Anti Jebakan Sajian menghitung total gula, sdt, Grade A–D & peringatan', () {
      final SugarLabelResult tehKemasan = SugarLabelService.calculateLocally(
        namaProduk: 'Teh Kemasan 500ml',
        gulaPerSajianGram: 12,
        jumlahSajian: 2,
        kaloriPerSajian: 60,
        batasGulaUserGram: 25,
      );

      expect(tehKemasan.totalGulaGram, 24.0);
      expect(tehKemasan.totalGulaSdt, 6.0);
      expect(tehKemasan.totalKaloriKkal, 120);
      expect(tehKemasan.sugarGrade, 'D');
      expect(tehKemasan.persenBatasWho25g, 96.0);
      expect(tehKemasan.persenBatasKemenkes50g, 48.0);
      expect(tehKemasan.peringatanSajian, isNotNull);

      final SugarLabelResult tehTawar = SugarLabelService.calculateLocally(
        namaProduk: 'Teh Tawar',
        gulaPerSajianGram: 0,
        jumlahSajian: 1,
        kaloriPerSajian: 0,
      );
      expect(tehTawar.sugarGrade, 'A');
      expect(tehTawar.peringatanSajian, isNull);
    });

    test('ambang batas sugar_grade A-D dan is_padang_local sesuai BRD v4.0', () {
      expect(SugarLabelService.resolveGrade(0.0), 'A');
      expect(SugarLabelService.resolveGrade(1.0), 'A');
      expect(SugarLabelService.resolveGrade(1.1), 'B');
      expect(SugarLabelService.resolveGrade(5.0), 'B');
      expect(SugarLabelService.resolveGrade(5.1), 'C');
      expect(SugarLabelService.resolveGrade(15.0), 'C');
      expect(SugarLabelService.resolveGrade(15.1), 'D');

      final MenuItem padangMenu = MenuItem.fromJson(<String, dynamic>{
        'id': 99,
        'nama_menu': 'Asam Padeh Ikan Tongkol',
        'kategori_penyajian': 'beli_sehat',
        'estimasi_harga': 18000,
        'is_padang_local': true,
        'sugar_grade': 'A',
        'sumber_gizi': 'TKPI Kemenkes RI',
      });
      expect(padangMenu.isPadangLocal, isTrue);
      expect(padangMenu.sugarGrade, 'A');
    });
  });

  group('SehatYuk Padang v4.0 — Widget & 320dp Anti-Overflow Tests', () {
    testWidgets('PadangSwapScreen menampilkan Teh Talua, swap sehat, dan 0 overflow di 320dp', (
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
          home: PadangSwapScreen(service: PadangSwapService(apiClient)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Teh Talua Manis (1 Gelas)'), findsOneWidget);
      expect(find.textContaining('GOR H. Agus Salim'), findsWidgets);

      await tester.ensureVisible(find.byKey(const Key('swap_toggle_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('swap_toggle_1')));
      await tester.pumpAndSettle();

      expect(find.text('Kopi Kawa Daun / Teh Hijau Tawar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SugarLabelScreen menghitung Grade D + peringatan sajian & 0 overflow di 320dp', (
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
          home: SugarLabelScreen(
            service: SugarLabelService(apiClient),
            userSugarLimitGram: 25,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('label_check_submit_button')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.byKey(const Key('label_check_submit_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('label_check_submit_button')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('label_serving_warning')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('label_serving_warning')), findsOneWidget);
      expect(find.text('Grade D'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
