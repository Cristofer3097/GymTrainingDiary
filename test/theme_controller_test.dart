import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym/controllers/theme_controller.dart';
import 'package:gym/main.dart';
import 'package:gym/services/theme_preferences_service.dart';
import 'package:gym/settings.dart';
import 'package:gym/theme/app_themes.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DelayedThemePrefsService implements ThemePreferencesService {
  ThemeMode storedMode;

  _DelayedThemePrefsService({this.storedMode = ThemeMode.dark});

  @override
  Future<ThemeMode> getThemeMode() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return storedMode;
  }

  @override
  Future<void> setThemeMode(ThemeMode mode) async {
    storedMode = mode;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
    'ThemeController defaults to dark mode and persists light/dark choice across restarts',
    () async {
      final firstLaunchController = ThemeController();
      await firstLaunchController.initialize();

      expect(firstLaunchController.themeMode, ThemeMode.dark);
      expect(firstLaunchController.isLightMode, false);

      int notifications = 0;
      firstLaunchController.addListener(() => notifications++);

      await firstLaunchController.setLightMode(true);
      expect(firstLaunchController.themeMode, ThemeMode.light);
      expect(firstLaunchController.isLightMode, true);
      expect(notifications, 1);

      // Re-create controller simulating cold app relaunch.
      final secondLaunchController = ThemeController();
      await secondLaunchController.initialize();
      expect(secondLaunchController.themeMode, ThemeMode.light);
      expect(secondLaunchController.isLightMode, true);

      // Toggle back to dark mode and verify persistence.
      await secondLaunchController.setLightMode(false);
      final thirdLaunchController = ThemeController();
      await thirdLaunchController.initialize();
      expect(thirdLaunchController.themeMode, ThemeMode.dark);
      expect(thirdLaunchController.isLightMode, false);
    },
  );

  test(
    'ThemeController does not let slow initial read overwrite a newer user toggle',
    () async {
      final prefs = _DelayedThemePrefsService(storedMode: ThemeMode.dark);
      final controller = ThemeController(prefsService: prefs);

      final Future<void> initFuture = controller.initialize();
      await controller.setLightMode(true);
      await initFuture;

      expect(controller.themeMode, ThemeMode.light);
      expect(prefs.storedMode, ThemeMode.light);
    },
  );

  testWidgets(
    'Settings Light Mode switch updates app to white/orange theme and persists on restart',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'user_preferred_language': 'es',
      });

      final controller1 = ThemeController();
      await controller1.initialize();

      await tester.pumpWidget(
        MyApp(
          themeController: controller1,
          loadTemplates: () async => [],
        ),
      );
      await tester.pumpAndSettle();

      // Starts in Dark Mode by default.
      ThemeData homeTheme = Theme.of(tester.element(find.byType(HomeScreen)));
      expect(homeTheme.brightness, Brightness.dark);
      expect(homeTheme.appBarTheme.backgroundColor, colorAppBar);

      // Open Settings tab and toggle Light Mode ON.
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();

      final lightSwitchFinder = find.byKey(
        const ValueKey('settings_light_mode_switch'),
      );
      await tester.ensureVisible(lightSwitchFinder);
      await tester.pumpAndSettle();

      expect(tester.widget<SwitchListTile>(lightSwitchFinder).value, false);
      expect(find.text('Modo oscuro'), findsOneWidget);
      expect(find.text('Modo claro'), findsNothing);
      expect(find.text('Cambia la apariencia de la aplicación'), findsOneWidget);

      await tester.tap(lightSwitchFinder);
      await tester.pumpAndSettle();

      // Verify Settings switch updated to orange light styling, dynamic title, and MaterialApp is light.
      final updatedLightSwitch = tester.widget<SwitchListTile>(
        lightSwitchFinder,
      );
      expect(updatedLightSwitch.value, true);
      expect(find.text('Modo claro'), findsOneWidget);
      expect(find.text('Modo oscuro'), findsNothing);
      expect(find.text('Cambia la apariencia de la aplicación'), findsOneWidget);
      expect(
        updatedLightSwitch.trackColor?.resolve({WidgetState.selected}),
        AppThemes.naranjaPrincipal,
      );

      final ThemeData lightSettingsTheme = Theme.of(
        tester.element(find.byType(Settings)),
      );
      expect(lightSettingsTheme.brightness, Brightness.light);
      expect(
        lightSettingsTheme.appBarTheme.backgroundColor,
        AppThemes.naranjaPrincipal,
      );
      expect(
        lightSettingsTheme.scaffoldBackgroundColor,
        AppThemes.fondoClaro,
      );
      expect(lightSettingsTheme.colorScheme.surface, AppThemes.superficieClara);
      expect(lightSettingsTheme.colorScheme.onSurface, AppThemes.textoOscuro);

      // Check Home tab in Light Mode renders white surface + readable dark text + orange navbar active state.
      await tester.tap(find.text('Diario'));
      await tester.pumpAndSettle();

      homeTheme = Theme.of(tester.element(find.byType(HomeScreen)));
      expect(homeTheme.brightness, Brightness.light);
      expect(homeTheme.appBarTheme.backgroundColor, AppThemes.naranjaPrincipal);
      final Text activeDiaryNavLabel = tester.widget<Text>(find.text('Diario'));
      expect(activeDiaryNavLabel.style?.color, AppThemes.naranjaPrincipal);
      final Text inactiveSettingsNavLabel =
          tester.widget<Text>(find.text('Configuración'));
      expect(
        inactiveSettingsNavLabel.style?.color,
        AppThemes.textoSecundarioClaro,
      );

      // Simulate restarting the app with a fresh ThemeController reading persisted SharedPreferences.
      final controller2 = ThemeController();
      await controller2.initialize();
      expect(controller2.themeMode, ThemeMode.light);

      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('restarted_app'),
          themeController: controller2,
          loadTemplates: () async => [],
        ),
      );
      await tester.pumpAndSettle();

      final restartedTheme = Theme.of(tester.element(find.byType(HomeScreen)));
      expect(restartedTheme.brightness, Brightness.light);
      expect(
        restartedTheme.appBarTheme.backgroundColor,
        AppThemes.naranjaPrincipal,
      );

      // Verify Settings switch remembers ON state after restart and can switch back to Dark Mode.
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      await tester.ensureVisible(lightSwitchFinder);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(lightSwitchFinder).value, true);
      expect(find.text('Modo claro'), findsOneWidget);

      await tester.tap(lightSwitchFinder);
      await tester.pumpAndSettle();
      expect(find.text('Modo oscuro'), findsOneWidget);

      final controller3 = ThemeController();
      await controller3.initialize();
      expect(controller3.themeMode, ThemeMode.dark);
    },
  );
}
