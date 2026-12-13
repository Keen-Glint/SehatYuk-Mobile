import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sehatyuk_mobile/app.dart';
import 'package:sehatyuk_mobile/core/network/api_client.dart';
import 'package:sehatyuk_mobile/core/network/api_exception.dart';
import 'package:sehatyuk_mobile/core/storage/token_storage.dart';
import 'package:sehatyuk_mobile/core/utils/formatters.dart';
import 'package:sehatyuk_mobile/features/auth/screens/auth_screen.dart';
import 'package:sehatyuk_mobile/features/auth/services/auth_service.dart';
import 'package:sehatyuk_mobile/features/auth/state/auth_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Formatters', () {
    test('formatRupiah menangani Rp0, positif, dan negatif (over_budget)', () {
      expect(formatRupiah(0), 'Rp0');
      expect(formatRupiah(15000), 'Rp15.000');
      expect(formatRupiah(2500000), 'Rp2.500.000');
      expect(formatRupiah(-5500), '-Rp5.500');
    });
  });

  group('ApiClient error handling & Sanctum token', () {
    test('mengirim Bearer token dan memicu onUnauthorized saat 401', () async {
      final TokenStorage storage = TokenStorage();
      await storage.writeToken('expired-token-123');

      bool unauthorizedCalled = false;
      String? capturedAuthHeader;

      final MockClient mockHttp = MockClient((http.Request request) async {
        capturedAuthHeader = request.headers['Authorization'];
        return http.Response(
          jsonEncode(<String, Object?>{'message': 'Unauthenticated.'}),
          401,
        );
      });

      final ApiClient client = ApiClient(
        tokenStorage: storage,
        httpClient: mockHttp,
        baseUrl: 'http://127.0.0.1:8000/api/v1',
        onUnauthorized: () async {
          unauthorizedCalled = true;
          await storage.clearToken();
        },
      );

      await expectLater(
        () => client.get('/auth/me', requiresAuth: true),
        throwsA(
          isA<ApiException>()
              .having((ApiException e) => e.statusCode, 'statusCode', 401)
              .having((ApiException e) => e.isUnauthorized, 'isUnauthorized', true),
        ),
      );

      expect(capturedAuthHeader, 'Bearer expired-token-123');
      expect(unauthorizedCalled, isTrue);
      expect(await storage.readToken(), isNull);
    });

    test('menangani 403 Forbidden dan 422 field errors secara terstruktur', () async {
      final TokenStorage storage = TokenStorage();

      final MockClient mockHttp = MockClient((http.Request request) async {
        if (request.url.path.endsWith('/admin/status')) {
          return http.Response(
            jsonEncode(<String, Object?>{'message': 'Akses khusus admin.'}),
            403,
          );
        }
        return http.Response(
          jsonEncode(<String, Object?>{
            'message': 'Data tidak valid.',
            'errors': <String, Object?>{
              'email': <String>['Email sudah terdaftar.'],
            },
          }),
          422,
        );
      });

      final ApiClient client = ApiClient(
        tokenStorage: storage,
        httpClient: mockHttp,
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );

      await expectLater(
        () => client.get('/admin/status', requiresAuth: true),
        throwsA(
          isA<ApiException>()
              .having((ApiException e) => e.isForbidden, 'isForbidden', true),
        ),
      );

      await expectLater(
        () => client.post('/auth/register', body: <String, Object?>{}),
        throwsA(
          isA<ApiException>()
              .having((ApiException e) => e.isValidationError, 'isValidationError', true)
              .having(
                (ApiException e) => e.firstFieldError('email'),
                'email error',
                'Email sudah terdaftar.',
              ),
        ),
      );
    });
  });

  group('Auth flow & MainShell widget tests', () {
    testWidgets('AC-01: Register berhasil wajib pindah ke Login & prefill email', (
      WidgetTester tester,
    ) async {
      final TokenStorage storage = TokenStorage();
      final MockClient mockHttp = MockClient((http.Request request) async {
        if (request.url.path.endsWith('/auth/register')) {
          return http.Response(
            jsonEncode(<String, Object?>{
              'message': 'Registrasi akun berhasil.',
              'data': <String, Object?>{
                'user': <String, Object?>{
                  'id': 10,
                  'name': 'Budi Kos',
                  'email': 'budi@sehatyuk.id',
                  'role': 'user',
                },
              },
            }),
            201,
          );
        }
        return http.Response('{}', 404);
      });

      final ApiClient apiClient = ApiClient(
        tokenStorage: storage,
        httpClient: mockHttp,
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );
      final AuthController controller = AuthController(
        authService: AuthService(apiClient),
        tokenStorage: storage,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AuthScreen(
            authController: controller,
            initialMode: AuthMode.register,
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('register_name_field')),
        'Budi Kos',
      );
      await tester.enterText(
        find.byKey(const Key('register_email_field')),
        'budi@sehatyuk.id',
      );
      await tester.enterText(
        find.byKey(const Key('register_password_field')),
        'rahasia123',
      );
      await tester.enterText(
        find.byKey(const Key('register_confirm_field')),
        'rahasia123',
      );

      await tester.ensureVisible(find.byKey(const Key('register_submit_button')));
      await tester.tap(find.byKey(const Key('register_submit_button')));
      await tester.pumpAndSettle();

      // Wajib belum terautentikasi dan otomatis pindah ke tab Login.
      expect(controller.isAuthenticated, isFalse);
      expect(await storage.readToken(), isNull);
      expect(find.byKey(const Key('login_email_field')), findsOneWidget);
      expect(
        find.textContaining('Akun berhasil didaftarkan!'),
        findsOneWidget,
      );

      final TextFormField emailField = tester.widget<TextFormField>(
        find.byKey(const Key('login_email_field')),
      );
      expect(emailField.controller?.text, 'budi@sehatyuk.id');
    });

    testWidgets('MainShell menampilkan 4 tab navigasi sesuai Web & tombol Masuk', (
      WidgetTester tester,
    ) async {
      final TokenStorage storage = TokenStorage();
      final ApiClient apiClient = ApiClient(
        tokenStorage: storage,
        httpClient: MockClient((_) async => http.Response('{}', 200)),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );
      final AuthController controller = AuthController(
        authService: AuthService(apiClient),
        tokenStorage: storage,
      );

      await tester.pumpWidget(
        SehatYukApp(
          authController: controller,
          useGoogleFonts: false,
        ),
      );
      await tester.pumpAndSettle();

      final Finder navBar = find.byType(NavigationBar);
      expect(
        find.descendant(of: navBar, matching: find.text('Beranda')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Stok & Alat')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Masak vs Beli')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Kebiasaan')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('appbar_login_button')), findsOneWidget);
    });
  });
}
