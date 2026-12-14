import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/nutrition_utils.dart';
import '../../auth/state/auth_controller.dart';
import '../models/body_profile.dart';
import '../services/profile_service.dart';

class ProfileController extends ChangeNotifier {
  ProfileController({
    required this._service,
    required this._authController,
  });

  final ProfileService _service;
  final AuthController _authController;

  BodyProfile _profile = BodyProfile.defaults();
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  BodyProfile get profile => _profile;
  NutritionTargets get targets => _profile.targets;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  Future<void> loadProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _service.loadProfile(
        isAuthenticated: _authController.isAuthenticated,
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> saveProfile(BodyProfile nextProfile) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _service.saveProfile(
        profile: nextProfile,
        isAuthenticated: _authController.isAuthenticated,
      );
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
