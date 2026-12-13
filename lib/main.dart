import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app.dart';
import 'core/network/api_client.dart';
import 'core/storage/token_storage.dart';
import 'features/auth/services/auth_service.dart';
import 'features/auth/state/auth_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } on Object catch (error) {
    debugPrint(
      'Info: .env tidak termuat ($error), menggunakan default API_BASE_URL.',
    );
  }

  final TokenStorage tokenStorage = TokenStorage();
  late final AuthController authController;

  final ApiClient apiClient = ApiClient(
    tokenStorage: tokenStorage,
    onUnauthorized: () => authController.handleUnauthorized(),
  );

  final AuthService authService = AuthService(apiClient);
  authController = AuthController(
    authService: authService,
    tokenStorage: tokenStorage,
  );

  await authController.bootstrapSession();

  runApp(
    SehatYukApp(
      authController: authController,
      apiClient: apiClient,
    ),
  );
}
