import 'package:flutter/material.dart';

import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_motion.dart';
import 'core/widgets/brand_logo.dart';
import 'core/widgets/state_views.dart';
import 'features/auth/models/auth_user.dart';
import 'features/auth/screens/auth_screen.dart';
import 'features/auth/state/auth_controller.dart';
import 'features/compare/models/menu_item.dart';
import 'features/compare/screens/compare_screen.dart';
import 'features/compare/services/menu_service.dart';
import 'features/daily_log/screens/daily_log_screen.dart';
import 'features/daily_log/services/daily_log_service.dart';
import 'features/daily_log/state/daily_log_controller.dart';
import 'features/habits/screens/habits_screen.dart';
import 'features/habits/services/habits_service.dart';
import 'features/home/screens/home_screen.dart';
import 'features/home/services/home_service.dart';
import 'features/padang_swap/models/padang_swap_item.dart';
import 'features/padang_swap/screens/padang_swap_screen.dart';
import 'features/padang_swap/services/padang_swap_service.dart';
import 'features/pantry/screens/pantry_screen.dart';
import 'features/pantry/services/pantry_service.dart';
import 'features/profile/screens/profile_screen.dart';
import 'features/profile/services/profile_service.dart';
import 'features/profile/state/profile_controller.dart';
import 'features/sugar_label/models/sugar_label_result.dart';
import 'features/sugar_label/screens/sugar_label_screen.dart';
import 'features/sugar_label/services/sugar_label_service.dart';
import 'features/vision/screens/snap_meal_screen.dart';
import 'features/vision/services/vision_service.dart';
import 'features/meal_plan/models/meal_plan.dart';
import 'features/meal_plan/screens/meal_plan_screen.dart';
import 'features/meal_plan/services/meal_plan_service.dart';

class SehatYukApp extends StatefulWidget {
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
  State<SehatYukApp> createState() => _SehatYukAppState();
}

class _SehatYukAppState extends State<SehatYukApp> {
  late final ProfileController _profileController;
  late final DailyLogController _dailyLogController;

  @override
  void initState() {
    super.initState();
    _profileController = ProfileController(
      service: ProfileService(widget.apiClient),
      authController: widget.authController,
    );
    _profileController.loadProfile();

    _dailyLogController = DailyLogController(
      service: DailyLogService(widget.apiClient),
      authController: widget.authController,
      profileController: _profileController,
    );
  }

  @override
  void dispose() {
    _dailyLogController.dispose();
    _profileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SehatYuk',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(useGoogleFonts: widget.useGoogleFonts),
      home: MainShell(
        authController: widget.authController,
        profileController: _profileController,
        homeService: HomeService(widget.apiClient),
        pantryService: PantryService(widget.apiClient),
        dailyLogController: _dailyLogController,
        menuService: MenuService(widget.apiClient),
        habitsService: HabitsService(widget.apiClient),
        padangSwapService: PadangSwapService(widget.apiClient),
        sugarLabelService: SugarLabelService(widget.apiClient),
        visionService: VisionService(widget.apiClient),
        mealPlanService: MealPlanService(widget.apiClient),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.authController,
    required this.profileController,
    required this.homeService,
    required this.pantryService,
    required this.dailyLogController,
    required this.menuService,
    required this.habitsService,
    required this.padangSwapService,
    required this.sugarLabelService,
    required this.visionService,
    required this.mealPlanService,
  });

  final AuthController authController;
  final ProfileController profileController;
  final HomeService homeService;
  final PantryService pantryService;
  final DailyLogController dailyLogController;
  final MenuService menuService;
  final HabitsService habitsService;
  final PadangSwapService padangSwapService;
  final SugarLabelService sugarLabelService;
  final VisionService visionService;
  final MealPlanService mealPlanService;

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

  void _openProfileScreen() {
    Navigator.of(context).push(
      buildOriginRoute<void>(
        alignment: Alignment.topRight,
        builder: (BuildContext context) => ProfileScreen(
          controller: widget.profileController,
        ),
      ),
    );
  }

  void _openPadangSwapScreen() {
    Navigator.of(context).push(
      buildOriginRoute<void>(
        builder: (BuildContext context) => PadangSwapScreen(
          service: widget.padangSwapService,
          onLogAlternative: (PadangSwapItem item) {
            return widget.dailyLogController.addFoodLog(
              menuId: item.alternatifSehat.menuId,
              namaMakanan: item.alternatifSehat.namaMenu,
              waktuMakan: item.kategori == 'minuman'
                  ? 'minuman_camilan'
                  : 'siang',
              hargaAktual: 0,
              porsi: 1.0,
              kaloriPerPorsi: item.alternatifSehat.kaloriKkal,
              gulaPerPorsiGram: item.alternatifSehat.gulaGram,
            );
          },
        ),
      ),
    );
  }

  void _openSugarLabelScreen() {
    Navigator.of(context).push(
      buildOriginRoute<void>(
        builder: (BuildContext context) => SugarLabelScreen(
          service: widget.sugarLabelService,
          userSugarLimitGram: widget.profileController.targets.batasGulaGram,
          onLogResult: (SugarLabelResult result) {
            return widget.dailyLogController.addFoodLog(
              menuId: null,
              namaMakanan: result.namaProduk,
              waktuMakan: 'minuman_camilan',
              hargaAktual: 0,
              porsi: 1.0,
              kaloriPerPorsi: result.totalKaloriKkal,
              gulaPerPorsiGram: result.totalGulaGram,
            );
          },
        ),
      ),
    );
  }

  void _openSnapMealScreen() {
    Navigator.of(context).push(
      buildOriginRoute<void>(
        builder: (BuildContext context) => SnapMealScreen(
          service: widget.visionService,
          onLogAnalyzedMeal: ({
            required String namaMakanan,
            required String waktuMakan,
            required double porsi,
            required int kaloriAktual,
            required double gulaAktualGram,
            required double proteinAktualGram,
          }) {
            final String label = porsi == 1.0
                ? namaMakanan
                : '$namaMakanan (${porsi % 1 == 0 ? porsi.toInt() : porsi}x)';
            return widget.dailyLogController.addFoodLog(
              menuId: null,
              namaMakanan: label,
              waktuMakan: waktuMakan,
              hargaAktual: 0,
              porsi: 1.0,
              kaloriPerPorsi: kaloriAktual,
              gulaPerPorsiGram: gulaAktualGram,
            );
          },
        ),
      ),
    );
  }

  void _openMealPlanScreen() {
    Navigator.of(context).push(
      buildOriginRoute<void>(
        builder: (BuildContext context) => MealPlanScreen(
          service: widget.mealPlanService,
          defaultBudgetHarian:
              widget.profileController.profile.budgetHarianDefault,
          targetKaloriHarian:
              widget.profileController.targets.targetKaloriKkal,
          batasGulaGram: widget.profileController.targets.batasGulaGram,
          onLogSlot: (String slot, MealPlanSlotItem item) {
            return widget.dailyLogController.addFoodLog(
              menuId: item.id > 0 && item.id < 1000 ? item.id : null,
              namaMakanan: item.namaMenu,
              waktuMakan: slot,
              hargaAktual: item.estimasiHarga,
              porsi: 1.0,
              kaloriPerPorsi: item.kaloriKkal,
              gulaPerPorsiGram: item.gulaGram,
            );
          },
        ),
      ),
    );
  }

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _handleQuickLogMenu(MenuItem menu) {
    return widget.dailyLogController.quickLogMenu(menu);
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
            onLogMenu: _handleQuickLogMenu,
            onOpenSnapMeal: _openSnapMealScreen,
            onOpenPadangSwap: _openPadangSwapScreen,
            onOpenSugarLabel: _openSugarLabelScreen,
            onOpenMealPlan: _openMealPlanScreen,
          ),
          PantryScreen(
            pantryService: widget.pantryService,
            onLogMenu: _handleQuickLogMenu,
          ),
          DailyLogScreen(controller: widget.dailyLogController),
          CompareScreen(
            menuService: widget.menuService,
            onLogMenu: _handleQuickLogMenu,
          ),
          HabitsScreen(
            habitsService: widget.habitsService,
            authController: widget.authController,
            onOpenAuth: _openAuthScreen,
          ),
        ];

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 14,
            title: const BrandLogo(
              subtitle: 'Padang • Diet & Gula',
            ),
            actions: <Widget>[
              IconButton(
                key: const Key('appbar_profile_button'),
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                tooltip: 'Profil Tubuh & Target Gizi',
                onPressed: _openProfileScreen,
                icon: const Icon(Icons.monitor_weight_outlined, size: 21),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: user != null
                    ? OutlinedButton.icon(
                        key: const Key('appbar_account_button'),
                        onPressed: _openAuthScreen,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(44, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          side: const BorderSide(color: AppColors.primaryBorder),
                          backgroundColor: AppColors.primarySoft,
                          foregroundColor: AppColors.primary,
                        ),
                        icon: const Icon(Icons.person_outline_rounded, size: 17),
                        label: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 72),
                          child: Text(
                            user.name.split(' ').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                    : ElevatedButton(
                        key: const Key('appbar_login_button'),
                        onPressed: _openAuthScreen,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(44, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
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
                  icon: Icon(Icons.edit_note_outlined),
                  selectedIcon: Icon(Icons.edit_note_rounded),
                  label: 'Catat',
                ),
                NavigationDestination(
                  icon: Icon(Icons.restaurant_menu_outlined),
                  selectedIcon: Icon(Icons.restaurant_menu_rounded),
                  label: 'Katalog',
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
