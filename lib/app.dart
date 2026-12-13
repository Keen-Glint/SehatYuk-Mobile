import 'package:flutter/material.dart';

import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/brand_logo.dart';
import 'core/widgets/state_views.dart';
import 'features/auth/models/auth_user.dart';
import 'features/auth/screens/auth_screen.dart';
import 'features/auth/state/auth_controller.dart';
import 'features/compare/screens/compare_screen.dart';
import 'features/compare/services/menu_service.dart';
import 'features/habits/screens/habits_screen.dart';
import 'features/habits/services/habits_service.dart';
import 'features/home/screens/home_screen.dart';
import 'features/home/services/home_service.dart';
import 'features/pantry/screens/pantry_screen.dart';
import 'features/pantry/services/pantry_service.dart';

class SehatYukApp extends StatelessWidget {
  const SehatYukApp({
    super.key,
    required this.authController,
    required this.apiClient,
    this.useGoogleFonts = true,
  });

  final AuthController authController;
  final ApiClient apiClient;
  final bool useGoogleFonts;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SehatYuk',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(useGoogleFonts: useGoogleFonts),
      home: MainShell(
        authController: authController,
        homeService: HomeService(apiClient),
        pantryService: PantryService(apiClient),
        menuService: MenuService(apiClient),
        habitsService: HabitsService(apiClient),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.authController,
    required this.homeService,
    required this.pantryService,
    required this.menuService,
    required this.habitsService,
  });

  final AuthController authController;
  final HomeService homeService;
  final PantryService pantryService;
  final MenuService menuService;
  final HabitsService habitsService;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  void _openAuthScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => AuthScreen(
          authController: widget.authController,
        ),
      ),
    );
  }

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (BuildContext context, _) {
        final AuthUser? user = widget.authController.user;

        if (widget.authController.isBootstrapping) {
          return const Scaffold(
            body: LoadingStateView(message: 'Memeriksa sesi akun SehatYuk...'),
          );
        }

        final List<Widget> pages = <Widget>[
          HomeScreen(
            homeService: widget.homeService,
            onNavigateTab: _selectTab,
          ),
          PantryScreen(pantryService: widget.pantryService),
          CompareScreen(menuService: widget.menuService),
          HabitsScreen(
            habitsService: widget.habitsService,
            authController: widget.authController,
            onOpenAuth: _openAuthScreen,
          ),
        ];

        return Scaffold(
          appBar: AppBar(
            title: const BrandLogo(),
            actions: <Widget>[
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: user != null
                    ? OutlinedButton.icon(
                        key: const Key('appbar_account_button'),
                        onPressed: _openAuthScreen,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          side: const BorderSide(color: AppColors.primaryBorder),
                          backgroundColor: AppColors.primarySoft,
                          foregroundColor: AppColors.primary,
                        ),
                        icon: const Icon(Icons.person_outline_rounded, size: 18),
                        label: Text(
                          user.name.split(' ').first,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    : ElevatedButton(
                        key: const Key('appbar_login_button'),
                        onPressed: _openAuthScreen,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        child: const Text('Masuk'),
                      ),
              ),
            ],
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1),
            ),
          ),
          body: IndexedStack(
            index: _selectedIndex,
            children: pages,
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _selectTab,
              destinations: const <NavigationDestination>[
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Beranda',
                ),
                NavigationDestination(
                  icon: Icon(Icons.kitchen_outlined),
                  selectedIcon: Icon(Icons.kitchen_rounded),
                  label: 'Stok & Alat',
                ),
                NavigationDestination(
                  icon: Icon(Icons.restaurant_menu_outlined),
                  selectedIcon: Icon(Icons.restaurant_menu_rounded),
                  label: 'Masak vs Beli',
                ),
                NavigationDestination(
                  icon: Icon(Icons.favorite_outline_rounded),
                  selectedIcon: Icon(Icons.favorite_rounded),
                  label: 'Kebiasaan',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
