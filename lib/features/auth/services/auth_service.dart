import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/auth_user.dart';

class AuthService {
  const AuthService(this._apiClient);

  final ApiClient _apiClient;

  /// FR-01: Registrasi akun baru. Tidak langsung login; pengguna wajib masuk lewat halaman Login.
  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final Map<String, dynamic> response = await _apiClient.post(
      '/auth/register',
      body: <String, Object?>{
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );

    final Object? data = response['data'];
    if (data is Map<String, dynamic> && data['user'] is Map<String, dynamic>) {
      return AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    }

    throw const ApiException(
      message: 'Respons registrasi tidak sesuai format yang diharapkan.',
    );
  }

  /// FR-01: Login akun dan menerima token Sanctum.
  Future<AuthLoginResult> login({
    required String email,
    required String password,
  }) async {
    final Map<String, dynamic> response = await _apiClient.post(
      '/auth/login',
      body: <String, Object?>{
        'email': email.trim(),
        'password': password,
      },
    );

    final Object? data = response['data'];
    if (data is Map<String, dynamic> &&
        data['token'] is String &&
        data['user'] is Map<String, dynamic>) {
      return AuthLoginResult(
        token: data['token'] as String,
        user: AuthUser.fromJson(data['user'] as Map<String, dynamic>),
      );
    }

    throw const ApiException(
      message: 'Respons masuk tidak valid. Token autentikasi tidak ditemukan.',
    );
  }

  Future<AuthUser> fetchMe() async {
    final Map<String, dynamic> response = await _apiClient.get(
      '/auth/me',
      requiresAuth: true,
    );

    final Object? data = response['data'];
    if (data is Map<String, dynamic> && data['user'] is Map<String, dynamic>) {
      return AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    }

    throw const ApiException(
      message: 'Data akun tidak valid dari server.',
    );
  }

  Future<void> logout() async {
    await _apiClient.post('/auth/logout', requiresAuth: true);
  }
}
