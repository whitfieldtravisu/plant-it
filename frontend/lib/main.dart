import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:plant_it/config/dependencies.dart';
import 'package:plant_it/data/repository/user_setting_repository.dart';
import 'package:plant_it/data/service/notification_service.dart';
import 'package:plant_it/data/service/scheduling_service.dart';
import 'package:plant_it/data/service/search/cache/app_cache.dart';
import 'package:plant_it/data/service/search/cache/app_cache_pref.dart';
import 'package:plant_it/data/service/search/species_searcher_facade.dart';
import 'package:plant_it/database/database.dart';
import 'package:plant_it/l10n/generated/app_localizations.dart';
import 'package:plant_it/ui/core/ui/scroll_behaviour.dart';
import 'package:plant_it/utils/theme_mode_controller.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'routing/router.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      if (task == SchedulingService.taskName) {
        NotificationService notificationService = NotificationService.noParam();
        await notificationService.sendDueReminderNotifications();
      }
      if (task == AppCache.taskName) {
        SharedPreferences pref = await SharedPreferences.getInstance();

  if (pref.getBool('preset_schedule_initialized_v1') != true) {
    try {
      final AppDatabase initDb = AppDatabase();
      final SchedulingService initScheduler = SchedulingService(
        userSettingRepository: UserSettingRepository(db: initDb),
        workmanager: Workmanager(),
      );
      await initScheduler.updateSchedule();
      await initDb.close();
      NotificationService.noParam().requireNotificationPermission();
      await pref.setBool('preset_schedule_initialized_v1', true);
    } catch (_) {
      // Ignore on first-launch edge cases; user can toggle in Settings
    }
  }
        AppCachePref(pref: pref).clear();
      }
      return Future.value(true);
    } catch (error) {
      // ignore: avoid_print
      print('There is an error in the task $task: $error');
      return Future.error(error);
    }
  });
}

/// Default main method
void main() async {
  const String environment =
      String.fromEnvironment('ENV', defaultValue: 'prod');
  WidgetsFlutterBinding.ensureInitialized();

  await Workmanager().initialize(
    callbackDispatcher,
    //isInDebugMode: true,
  );

  await NotificationService.noParam().initialize();

  Duration cacheRetention = Duration(days: 7);
  Workmanager().registerPeriodicTask(
    "${AppCache.taskName}_${DateTime.timestamp()}",
    AppCache.taskName,
    initialDelay: cacheRetention,
    frequency: cacheRetention,
  );

  SharedPreferences pref = await SharedPreferences.getInstance();

  if (pref.getBool('preset_schedule_initialized_v1') != true) {
    try {
      final AppDatabase initDb = AppDatabase();
      final SchedulingService initScheduler = SchedulingService(
        userSettingRepository: UserSettingRepository(db: initDb),
        workmanager: Workmanager(),
      );
      await initScheduler.updateSchedule();
      await initDb.close();
      NotificationService.noParam().requireNotificationPermission();
      await pref.setBool('preset_schedule_initialized_v1', true);
    } catch (_) {
      // Ignore on first-launch edge cases; user can toggle in Settings
    }
  }
  SingleChildWidget cacheProvider = Provider<AppCache>(
    create: (context) => AppCachePref(pref: pref),
  );
  SingleChildWidget searchProvider = Provider(
    create: (context) => SpeciesSearcherFacade(
      localSearcher: context.read(),
      floraCodexSearcher: context.read(),
      cache: context.read(),
    ),
  );
  SingleChildWidget prefProvider = Provider<SharedPreferences>(
    create: (context) => pref,
  );
  final ThemeModeController themeModeController = ThemeModeController(pref);
  SingleChildWidget themeProvider = Provider<ThemeModeController>.value(
    value: themeModeController,
  );

  Logger.root.level = "dev" == environment ? Level.ALL : Level.WARNING;

  runApp(
    MultiProvider(
      providers: [
        ...providersLocal,
        cacheProvider,
        searchProvider,
        prefProvider,
        themeProvider,
      ],
      child: const MainApp(),
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  static const Color _forestGreen = Color(0xFF2E6F4E);
  static const Color _lightCanvas = Color(0xFFF5F7F4);
  static const Color _darkCanvas = Color(0xFF121613);

  ThemeData _buildLightTheme() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: _forestGreen,
      brightness: Brightness.light,
      surface: _lightCanvas,
    ).copyWith(
      primary: _forestGreen,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFDCEEE2),
      onPrimaryContainer: const Color(0xFF163D29),
      secondary: const Color(0xFF557A66),
      secondaryContainer: const Color(0xFFE7F0EA),
      onSecondaryContainer: const Color(0xFF1D3A2A),
      tertiary: const Color(0xFFD97706),
      surface: _lightCanvas,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: const Color(0xFFEDF2EC),
      surfaceContainerHigh: const Color(0xFFE5ECE5),
      outlineVariant: const Color(0xFFE0E7E0),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _lightCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: _lightCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE3EAE3), width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFFDCEEE2),
        elevation: 6,
        shadowColor: Colors.black12,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final bool selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? _forestGreen : const Color(0xFF5E6B62),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? _forestGreen : const Color(0xFF5E6B62),
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: _forestGreen,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: const WidgetStatePropertyAll(Colors.white),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shadowColor: const WidgetStatePropertyAll(Color(0x14000000)),
        elevation: const WidgetStatePropertyAll(2),
        side: const WidgetStatePropertyAll(
          BorderSide(color: Color(0xFFE3EAE3), width: 1),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: _forestGreen,
      brightness: Brightness.dark,
      surface: _darkCanvas,
    ).copyWith(
      primary: const Color(0xFF63C18D),
      onPrimary: const Color(0xFF0A2918),
      primaryContainer: const Color(0xFF1E4431),
      onPrimaryContainer: const Color(0xFFD2F3DF),
      secondaryContainer: const Color(0xFF213328),
      onSecondaryContainer: const Color(0xFFCDE5D6),
      tertiary: const Color(0xFFF59E0B),
      surface: _darkCanvas,
      surfaceContainerLowest: const Color(0xFF19201B),
      surfaceContainerLow: const Color(0xFF1B231E),
      surfaceContainer: const Color(0xFF212A24),
      surfaceContainerHigh: const Color(0xFF28322B),
      outlineVariant: const Color(0xFF2C3730),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _darkCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: _darkCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1B231E),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF2A352E), width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF181F1A),
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFF1F4733),
        elevation: 0,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: const Color(0xFF47A672),
        foregroundColor: const Color(0xFF082214),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: const WidgetStatePropertyAll(Color(0xFF1B231E)),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        side: const WidgetStatePropertyAll(
          BorderSide(color: Color(0xFF2A352E), width: 1),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeModeController themeController =
        context.read<ThemeModeController>();
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeController,
      builder: (context, themeMode, _) {
        return MaterialApp.router(
          locale: const Locale('zh'),
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          scrollBehavior: AppCustomScrollBehavior(),
          debugShowCheckedModeBanner: false,
          theme: _buildLightTheme(),
          darkTheme: _buildDarkTheme(),
          themeMode: themeMode,
          routerConfig: router(),
        );
      },
    );
  }
}
