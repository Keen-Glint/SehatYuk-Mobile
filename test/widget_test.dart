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
import 'package:sehatyuk_mobile/features/compare/screens/compare_screen.dart';
import 'package:sehatyuk_mobile/features/compare/services/menu_service.dart';
import 'package:sehatyuk_mobile/features/habits/screens/habits_screen.dart';
import 'package:sehatyuk_mobile/features/habits/services/habits_service.dart';
import 'package:sehatyuk_mobile/features/home/screens/home_screen.dart';
import 'package:sehatyuk_mobile/features/home/services/home_service.dart';
import 'package:sehatyuk_mobile/features/pantry/screens/pantry_screen.dart';
import 'package:sehatyuk_mobile/features/pantry/services/pantry_service.dart';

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
        httpClient: MockClient((http.Request request) async {
          final String path = request.url.path;
          if (path.endsWith('/home-summary')) {
            return http.Response(_mockHomeSummaryJson(), 200);
          }
          if (path.endsWith('/recommendations/preview')) {
            return http.Response(_mockRecommendationJson(), 200);
          }
          if (path.endsWith('/menus')) {
            return http.Response(jsonEncode(<String, Object?>{'data': <Object?>[]}), 200);
          }
          if (path.endsWith('/articles')) {
            return http.Response(
              jsonEncode(<String, Object?>{
                'data': <String, Object?>{
                  'categories': <String>[],
                  'articles': <Object?>[],
                },
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );
      final AuthController controller = AuthController(
        authService: AuthService(apiClient),
        tokenStorage: storage,
      );

      await tester.pumpWidget(
        SehatYukApp(
          authController: controller,
          apiClient: apiClient,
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
        find.descendant(of: navBar, matching: find.text('Catat')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Katalog')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Kebiasaan')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('appbar_login_button')), findsOneWidget);
    });
  });

  group('Phase 2 Live Screens & Adversarial QA', () {
    testWidgets('HomeScreen menampilkan live summary & state error dengan tombol retry', (
      WidgetTester tester,
    ) async {
      int callCount = 0;
      final ApiClient apiClient = ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: MockClient((http.Request request) async {
          callCount++;
          if (callCount == 1) {
            return http.Response(
              jsonEncode(<String, Object?>{'message': 'Server sedang sibuk.'}),
              500,
            );
          }
          return http.Response(_mockHomeSummaryJson(), 200);
        }),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeScreen(
              homeService: HomeService(apiClient),
              onNavigateTab: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Server sedang sibuk.'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Nasi Telur Orak-Arik'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Nasi Telur Orak-Arik'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Panduan Minum Air Harian'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Panduan Minum Air Harian'), findsOneWidget);
    });

    testWidgets('PantryScreen menangani tanpa_alat, bahan_kurang Tier 2, & over_budget jujur', (
      WidgetTester tester,
    ) async {
      Map<String, dynamic>? lastRequestBody;
      final ApiClient apiClient = ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: MockClient((http.Request request) async {
          lastRequestBody =
              jsonDecode(request.body) as Map<String, dynamic>;
          final List<dynamic> tools =
              lastRequestBody!['alat_masak'] as List<dynamic>;
          final int budget = lastRequestBody!['sisa_anggaran'] as int;

          if (tools.contains('tanpa_alat') || budget < 0) {
            return http.Response(
              _mockRecommendationJson(
                budgetStatus: budget < 0 ? 'over_budget' : 'safe',
                sisaAnggaran: budget,
                primaryTier: 'tier_3',
              ),
              200,
            );
          }
          return http.Response(_mockRecommendationJson(), 200);
        }),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PantryScreen(pantryService: PantryService(apiClient)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Kurang: Tempe'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Kurang: Tempe'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('tool_chip_tanpa_alat')),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('tool_chip_tanpa_alat')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tool_chip_tanpa_alat')));
      await tester.pump();

      await tester.scrollUntilVisible(
        find.byKey(const Key('budget_preset_-5000')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('budget_preset_-5000')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('budget_preset_-5000')));
      await tester.pumpAndSettle();

      expect(lastRequestBody?['alat_masak'], <String>['tanpa_alat']);
      expect(lastRequestBody?['sisa_anggaran'], -5000);
      await tester.scrollUntilVisible(
        find.text('Melewati Anggaran'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Melewati Anggaran'), findsOneWidget);
      expect(find.text('Sisa: -Rp5.000'), findsOneWidget);
    });

    testWidgets('CompareScreen memuat katalog & membuka MenuDetailSheet saat ditekan', (
      WidgetTester tester,
    ) async {
      final ApiClient apiClient = ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: MockClient((http.Request request) async {
          return http.Response(
            jsonEncode(<String, Object?>{
              'data': <Map<String, Object?>>[
                <String, Object?>{
                  'id': 1,
                  'nama_menu': 'Tumis Kangkung Tahu',
                  'kategori': 'masak',
                  'estimasi_harga': 6000,
                  'alat_masak': <String>['kompor', 'wajan'],
                  'bahan_utama': <String>['sayur_hijau', 'tahu'],
                  'tag': 'hemat',
                  'deskripsi': 'Tumis sayur hijau cepat dan bergizi.',
                  'cara_buat': '1. Tumis bawang\n2. Masukkan tahu dan kangkung.',
                },
              ],
            }),
            200,
          );
        }),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompareScreen(menuService: MenuService(apiClient)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tumis Kangkung Tahu'), findsOneWidget);

      await tester.tap(find.text('Tumis Kangkung Tahu'));
      await tester.pumpAndSettle();

      expect(find.text('Cara Pembuatan Praktis'), findsOneWidget);
    });

    testWidgets('HabitsScreen menampilkan ajakan masuk saat guest & Radar saat login', (
      WidgetTester tester,
    ) async {
      final TokenStorage storage = TokenStorage();
      final ApiClient apiClient = ApiClient(
        tokenStorage: storage,
        httpClient: MockClient((http.Request request) async {
          final String path = request.url.path;
          if (path.endsWith('/articles')) {
            return http.Response(_mockArticlesJson(), 200);
          }
          if (path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode(<String, Object?>{
                'data': <String, Object?>{
                  'token': 'valid-token',
                  'user': <String, Object?>{
                    'id': 1,
                    'name': 'Rani Kos',
                    'email': 'rani@sehatyuk.id',
                    'role': 'user',
                  },
                },
              }),
              200,
            );
          }
          if (path.endsWith('/trends/weekly')) {
            return http.Response(_mockWeeklyTrendJson(), 200);
          }
          return http.Response('{}', 404);
        }),
        baseUrl: 'http://127.0.0.1:8000/api/v1',
      );

      final AuthController authController = AuthController(
        authService: AuthService(apiClient),
        tokenStorage: storage,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HabitsScreen(
              habitsService: HabitsService(apiClient),
              authController: authController,
              onOpenAuth: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('habits_login_cta')), findsOneWidget);
      expect(find.text('Panduan Minum Air Harian'), findsOneWidget);

      await authController.login(
        email: 'rani@sehatyuk.id',
        password: 'password123',
      );
      await tester.pumpAndSettle();

      expect(find.text('Pengingat Asupan Air Minum'), findsOneWidget);
      expect(find.text('Ringkasan 7 Hari Terakhir'), findsOneWidget);
    });
  });
}

String _mockHomeSummaryJson() {
  return jsonEncode(<String, Object?>{
    'data': <String, Object?>{
      'stats': <String, Object?>{
        'total_menu_aktif': 120,
        'total_menu_masak': 80,
        'total_menu_warteg': 40,
        'total_artikel_terbit': 4,
        'batas_tanggal_tua': 15000,
      },
      'featured_menus': <Map<String, Object?>>[
        <String, Object?>{
          'id': 1,
          'nama_menu': 'Nasi Telur Orak-Arik',
          'kategori': 'masak',
          'estimasi_harga': 0,
          'alat_masak': <String>['rice_cooker'],
          'bahan_utama': <String>['beras', 'telur'],
          'deskripsi': 'Olahan cepat dari stok telur dan beras kos.',
        },
      ],
      'latest_articles': <Map<String, Object?>>[
        <String, Object?>{
          'id': 1,
          'judul': 'Panduan Minum Air Harian',
          'kategori': 'Hidrasi',
          'isi_konten': 'Penuhi kecukupan air minum secara bertahap.',
          'sumber': 'Kemenkes RI',
          'url_sumber': 'https://kemkes.go.id',
        },
      ],
    },
  });
}

String _mockRecommendationJson({
  String budgetStatus = 'safe',
  int sisaAnggaran = 25000,
  String primaryTier = 'tier_1',
}) {
  return jsonEncode(<String, Object?>{
    'data': <String, Object?>{
      'budget_status': budgetStatus,
      'sisa_anggaran': sisaAnggaran,
      'primary_tier': primaryTier,
      'readiness': <String, Object?>{
        'status_code': 'siap_masak',
        'headline': 'BISA MASAK DARI STOK',
        'description': 'Rekomendasi 3-Tier disesuaikan dengan alat dan stokmu.',
      },
      'tiers': <String, Object?>{
        'tier_1_siap_masak': primaryTier == 'tier_3'
            ? <Object?>[]
            : <Map<String, Object?>>[
                <String, Object?>{
                  'id': 1,
                  'tier': 'tier_1',
                  'nama_menu': 'Nasi Telur Rice Cooker',
                  'kategori': 'masak',
                  'estimasi_harga': 0,
                  'alat_masak': <String>['rice_cooker'],
                  'bahan_utama': <String>['beras', 'telur'],
                  'bahan_kurang': <String>[],
                  'deskripsi': 'Masak langsung dari stok beras dan telur.',
                },
              ],
        'tier_2_beli_tambahan': primaryTier == 'tier_3'
            ? <Object?>[]
            : <Map<String, Object?>>[
                <String, Object?>{
                  'id': 2,
                  'tier': 'tier_2',
                  'nama_menu': 'Nasi Telur Tempe Kecap',
                  'kategori': 'masak',
                  'estimasi_harga': 4000,
                  'alat_masak': <String>['rice_cooker'],
                  'bahan_utama': <String>['beras', 'telur', 'tempe'],
                  'bahan_kurang': <String>['tempe'],
                  'deskripsi': 'Tambah tempe untuk protein nabati ekstra.',
                },
              ],
        'tier_3_terpaksa_beli': <Map<String, Object?>>[
          <String, Object?>{
            'id': 3,
            'tier': 'tier_3',
            'nama_menu': 'Paket Warteg Nasi Telur Sayur',
            'kategori': 'warteg',
            'estimasi_harga': 12000,
            'alat_masak': <String>['tanpa_alat'],
            'bahan_utama': <String>['beras', 'telur', 'sayur_hijau'],
            'bahan_kurang': <String>[],
            'deskripsi': 'Opsi beli praktis di warteg terdekat.',
          },
        ],
      },
    },
  });
}

String _mockArticlesJson() {
  return jsonEncode(<String, Object?>{
    'data': <String, Object?>{
      'categories': <String>['Hidrasi'],
      'articles': <Map<String, Object?>>[
        <String, Object?>{
          'id': 1,
          'judul': 'Panduan Minum Air Harian',
          'kategori': 'Hidrasi',
          'isi_konten': 'Jaga asupan cairan bertahap dari pagi hingga sore.',
          'sumber': 'Kemenkes RI',
          'url_sumber': 'https://kemkes.go.id',
        },
      ],
    },
  });
}

String _mockWeeklyTrendJson() {
  return jsonEncode(<String, Object?>{
    'data': <String, Object?>{
      'user_name': 'Rani Kos',
      'targets': <String, Object?>{
        'target_air_ml': 2000,
        'target_tidur_jam': 7.5,
        'budget_harian_default': 25000,
      },
      'summary': <String, Object?>{
        'logged_days': 5,
        'avg_air_ml': 1600,
        'avg_tidur_jam': 6.8,
        'total_aktivitas_menit': 90,
        'total_pengeluaran_7_hari': 85000,
      },
      'days': <Map<String, Object?>>[
        <String, Object?>{
          'tanggal': '2026-12-14',
          'label': 'Sen, 14 Des',
          'air_ml': 1500,
          'durasi_tidur': 7.0,
          'aktivitas_menit': 20,
          'budget_awal': 25000,
          'total_pengeluaran': 15000,
          'sisa_anggaran': 10000,
          'budget_status': 'survival_mode',
          'has_log': true,
        },
      ],
      'radar_cards': <Map<String, Object?>>[
        <String, Object?>{
          'code': 'hydration_afternoon',
          'tone': 'info',
          'title': 'Pengingat Asupan Air Minum',
          'message': 'Catatan minummu hari ini 800 ml dari target 2000 ml.',
        },
      ],
    },
  });
}
