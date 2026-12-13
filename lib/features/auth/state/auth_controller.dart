import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../models/auth_user.dart';
import '../services/auth_service.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required this._authService,
    required this._tokenStorage,
  });

  final AuthService _authService;
  final TokenStorage _tokenStorage;

  AuthUser? _user;
  bool _isBootstrapping = false;
  bool _isSubmitting = false;

  AuthUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isBootstrapping => _isBootstrapping;
  bool get isSubmitting => _isSubmitting;

  Future<void> bootstrapSession() async {
    _isBootstrapping = true;
    notifyListeners();

    try {
      final String? token = await _tokenStorage.readToken();
      if (token == null) {
        _user = null;
        return;
      }
      _user = await _authService.fetchMe();
    } on ApiException catch (error) {
      if (error.isUnauthorized || error.isForbidden) {
        await _tokenStorage.clearToken();
        _user = null;
      }
    } finally {
      _isBootstrapping = false;
      notifyListeners();
    }
  }

  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      // Sesuai FR-01 & AC-01: register TIDAK langsung menyimpan token / login.
      return await _authService.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final AuthLoginResult result = await _authService.login(
        email: email,
        password: password,
      );
      await _tokenStorage.writeToken(result.token);
      _user = result.user;
      notifyListeners();
      return result.user;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _isSubmitting = true;
    notifyListeners();

    try {
      await _authService.logout();
    } on ApiException {
      // Jika token sudah tidak berlaku di server, tetap bersihkan sesi lokal dengan rapi.
    } finally {
      await _tokenStorage.clearToken();
      _user = null;
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> handleUnauthorized() async {
    await _tokenStorage.clearToken();
    if (_user != null) {
      _user = null;
      notifyListeners();
    }
  }
}
