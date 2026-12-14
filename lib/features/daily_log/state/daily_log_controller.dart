import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../auth/state/auth_controller.dart';
import '../../compare/models/menu_item.dart';
import '../../profile/state/profile_controller.dart';
import '../models/daily_log_models.dart';
import '../services/daily_log_service.dart';

class DailyLogController extends ChangeNotifier {
  DailyLogController({
    required this._service,
    required this._authController,
    this._profileController,
  });

  final DailyLogService _service;
  final AuthController _authController;
  final ProfileController? _profileController;

  DailyLogRecord? _record;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  DailyLogRecord? get record => _record;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  int get targetAirMl =>
      _profileController?.targets.targetAirMl ??
      _authController.user?.profile?.targetAirMl ??
      2000;

  double get targetTidurJam =>
      _profileController?.profile.targetTidurJam ??
      _authController.user?.profile?.targetTidurJam ??
      7.5;

  int get targetKaloriKkal =>
      _profileController?.targets.targetKaloriKkal ?? 2000;

  int get batasGulaGram =>
      _profileController?.targets.batasGulaGram ?? 50;

  int get defaultBudget =>
      _profileController?.profile.budgetHarianDefault ??
      _authController.user?.profile?.budgetHarianDefault ??
      25000;

  Future<void> loadToday() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _record = await _service.loadToday(
        isAuthenticated: _authController.isAuthenticated,
        defaultBudget: defaultBudget,
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> saveCheckIn({
    double? beratBadanHariIni,
    required int airMl,
    required double durasiTidur,
    required int aktivitasMenit,
    required int budgetAwal,
    required List<String> bahanTersedia,
  }) async {
    final DailyLogRecord base = _record ??
        DailyLogRecord.emptyForDate(
          DailyLogService.todayDateKey(),
          defaultBudget: defaultBudget,
        );

    _isSaving = true;
    notifyListeners();

    try {
      _record = await _service.saveCheckIn(
        record: base.copyWith(
          beratBadanHariIni: beratBadanHariIni,
          airMl: airMl,
          durasiTidur: durasiTidur,
          aktivitasMenit: aktivitasMenit,
          budgetAwal: budgetAwal,
          bahanTersedia: bahanTersedia,
        ),
        isAuthenticated: _authController.isAuthenticated,
      );
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> addFoodLog({
    int? menuId,
    String? namaMakanan,
    required String waktuMakan,
    required int hargaAktual,
    double porsi = 1.0,
    int kaloriPerPorsi = 0,
    double gulaPerPorsiGram = 0.0,
  }) async {
    if (_record == null) {
      await loadToday();
    }
    final DailyLogRecord base = _record ??
        DailyLogRecord.emptyForDate(
          DailyLogService.todayDateKey(),
          defaultBudget: defaultBudget,
        );

    _isSaving = true;
    notifyListeners();

    try {
      _record = await _service.addFoodLog(
        currentRecord: base,
        menuId: menuId,
        namaMakanan: namaMakanan,
        waktuMakan: waktuMakan,
        hargaAktual: hargaAktual,
        porsi: porsi,
        kaloriPerPorsi: kaloriPerPorsi,
        gulaPerPorsiGram: gulaPerPorsiGram,
        isAuthenticated: _authController.isAuthenticated,
      );
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> quickLogMenu(
    MenuItem menu, {
    String waktuMakan = 'siang',
    double porsi = 1.0,
  }) {
    return addFoodLog(
      menuId: menu.id,
      namaMakanan: menu.namaMenu,
      waktuMakan: waktuMakan,
      hargaAktual: menu.estimasiHarga,
      porsi: porsi,
      kaloriPerPorsi: menu.kaloriKkal ?? 0,
      gulaPerPorsiGram: menu.gulaGram ?? 0.0,
    );
  }

  Future<void> deleteFoodLog(String entryId) async {
    final DailyLogRecord? current = _record;
    if (current == null) return;

    _isSaving = true;
    notifyListeners();

    try {
      _record = await _service.deleteFoodLog(
        currentRecord: current,
        entryId: entryId,
        isAuthenticated: _authController.isAuthenticated,
      );
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
