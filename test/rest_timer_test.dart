import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym/controllers/rest_timer_controller.dart';
import 'package:gym/models/rest_timer_state.dart';
import 'package:gym/services/notification_permission_service.dart';
import 'package:gym/services/rest_timer_platform_service.dart';
import 'package:gym/services/timer_preferences_service.dart';
import 'package:gym/settings.dart';
import 'package:gym/theme/app_themes.dart';
import 'package:gym/training_screen.dart';
import 'package:gym/widgets/timer.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryTimerPrefsService implements TimerPreferencesService {
  int defaultSeconds;
  int? endTimeEpochMs;
  bool notificationsEnabled;

  _InMemoryTimerPrefsService({
    this.defaultSeconds = 120,
    this.endTimeEpochMs,
    this.notificationsEnabled = false,
  });

  @override
  Future<int> getDefaultSeconds() async => defaultSeconds;

  @override
  Future<int?> getEndTimeEpochMs() async => endTimeEpochMs;

  @override
  Future<bool> getNotificationsEnabled() async => notificationsEnabled;

  @override
  Future<void> setDefaultSeconds(int seconds) async {
    defaultSeconds = seconds;
  }

  @override
  Future<void> setEndTimeEpochMs(int? epochMs) async {
    endTimeEpochMs = epochMs;
  }

  @override
  Future<void> setNotificationsEnabled(bool enabled) async {
    notificationsEnabled = enabled;
  }
}

class _FakeRestTimerPlatformService implements RestTimerPlatformService {
  final StreamController<RestTimerNativeSnapshot> _controller =
      StreamController<RestTimerNativeSnapshot>.broadcast();

  int scheduleCalls = 0;
  int cancelCalls = 0;
  int completeNowCalls = 0;
  int stopVibrationCalls = 0;
  int? syncedDefaultDurationSeconds;
  bool? lastScheduledShowNotification;
  int? lastScheduledEndTimeMs;
  int? lastScheduledDurationSeconds;

  RestTimerNativeSnapshot nativeState = const RestTimerNativeSnapshot();

  void emitNativeState(RestTimerNativeSnapshot snapshot) {
    nativeState = snapshot;
    _controller.add(snapshot);
  }

  @override
  Future<void> cancelAlarm() async {
    cancelCalls++;
    nativeState = RestTimerNativeSnapshot(
      isVibrating: nativeState.isVibrating,
      scheduledEndTimeMs: null,
      lastHandledEndTimeMs: nativeState.lastHandledEndTimeMs,
    );
  }

  @override
  Future<RestTimerNativeSnapshot> completeTimerNow({
    required int endTimeEpochMs,
    required int durationSeconds,
    required bool showNotification,
    required TimerNotificationMessages messages,
  }) async {
    completeNowCalls++;
    nativeState = RestTimerNativeSnapshot(
      isVibrating: true,
      scheduledEndTimeMs: null,
      lastHandledEndTimeMs: endTimeEpochMs,
    );
    return nativeState;
  }

  @override
  Future<RestTimerNativeSnapshot> getNativeState() async => nativeState;

  @override
  Stream<RestTimerNativeSnapshot> get onNativeStateChanged =>
      _controller.stream;

  @override
  Future<void> scheduleAlarm({
    required int endTimeEpochMs,
    required int durationSeconds,
    required bool showNotification,
    required TimerNotificationMessages messages,
  }) async {
    scheduleCalls++;
    lastScheduledEndTimeMs = endTimeEpochMs;
    lastScheduledDurationSeconds = durationSeconds;
    lastScheduledShowNotification = showNotification;
    nativeState = RestTimerNativeSnapshot(
      isVibrating: false,
      scheduledEndTimeMs: endTimeEpochMs,
      lastHandledEndTimeMs: nativeState.lastHandledEndTimeMs,
    );
  }

  @override
  Future<void> syncDefaultDuration(int durationSeconds) async {
    syncedDefaultDurationSeconds = durationSeconds;
  }

  @override
  Future<void> stopVibration() async {
    stopVibrationCalls++;
    nativeState = RestTimerNativeSnapshot(
      isVibrating: false,
      scheduledEndTimeMs: nativeState.scheduledEndTimeMs,
      lastHandledEndTimeMs: nativeState.lastHandledEndTimeMs,
    );
  }

  void dispose() {
    _controller.close();
  }
}

class _FakeNotificationPermissionService
    implements NotificationPermissionService {
  NotificationPermissionStatus status;
  NotificationPermissionStatus requestResult;
  bool openedSettings = false;

  _FakeNotificationPermissionService({
    this.status = NotificationPermissionStatus.denied,
    this.requestResult = NotificationPermissionStatus.granted,
  });

  @override
  Future<NotificationPermissionStatus> checkStatus() async => status;

  @override
  Future<bool> openSystemSettings() async {
    openedSettings = true;
    return true;
  }

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    status = requestResult;
    return requestResult;
  }
}

void main() {
  test(
    'RestTimerController resyncs elapsed time while app is in background and stops vibration cleanly',
    () async {
      DateTime fakeNow = DateTime.utc(2026, 1, 1, 12, 0, 0);
      final prefs = _InMemoryTimerPrefsService(
        defaultSeconds: 90,
        notificationsEnabled: true,
      );
      final platform = _FakeRestTimerPlatformService();
      final permissions = _FakeNotificationPermissionService(
        status: NotificationPermissionStatus.granted,
      );

      final controller = RestTimerController(
        prefsService: prefs,
        platformService: platform,
        permissionService: permissions,
        nowProvider: () => fakeNow,
      );

      await controller.initialize();
      expect(controller.state.initialSeconds, 90);
      expect(controller.state.remainingSeconds, 90);
      expect(controller.state.isRunning, false);

      await controller.startOrPause();
      expect(controller.state.isRunning, true);
      expect(platform.scheduleCalls, 1);
      expect(platform.lastScheduledShowNotification, true);
      final int scheduledEnd = platform.lastScheduledEndTimeMs!;

      // User watches a video in another app for 50 seconds.
      fakeNow = fakeNow.add(const Duration(seconds: 50));
      await controller.onAppResumed();
      expect(controller.state.isRunning, true);
      expect(controller.state.remainingSeconds, 40);

      // Native alarm completes in background at 90s; user returns at 95s.
      fakeNow = fakeNow.add(const Duration(seconds: 45));
      platform.nativeState = RestTimerNativeSnapshot(
        isVibrating: true,
        scheduledEndTimeMs: null,
        lastHandledEndTimeMs: scheduledEnd,
      );
      await controller.onAppResumed();

      expect(controller.state.isRunning, false);
      expect(controller.state.remainingSeconds, 0);
      expect(controller.state.isVibrating, true);
      expect(platform.completeNowCalls, 0);

      await controller.stopVibration();
      expect(controller.state.isVibrating, false);
      expect(platform.stopVibrationCalls, greaterThanOrEqualTo(2));

      controller.dispose();
      platform.dispose();
    },
  );

  test(
    'RestTimerController restores active wall-clock timer from persisted prefs after app restart',
    () async {
      final DateTime fakeNow = DateTime.utc(2026, 1, 1, 12, 0, 30);
      final int persistedEndMs =
          DateTime.utc(2026, 1, 1, 12, 1, 15).millisecondsSinceEpoch;
      final prefs = _InMemoryTimerPrefsService(
        defaultSeconds: 90,
        endTimeEpochMs: persistedEndMs,
        notificationsEnabled: true,
      );
      final platform = _FakeRestTimerPlatformService();
      final permissions = _FakeNotificationPermissionService(
        status: NotificationPermissionStatus.granted,
      );

      final controller = RestTimerController(
        prefsService: prefs,
        platformService: platform,
        permissionService: permissions,
        nowProvider: () => fakeNow,
      );

      await controller.initialize();
      expect(controller.state.isRunning, true);
      expect(controller.state.remainingSeconds, 45);

      controller.dispose();
      platform.dispose();
    },
  );

  test(
    'RestTimerController handles permission flow and reschedules running timer notification flag',
    () async {
      DateTime fakeNow = DateTime.utc(2026, 1, 1, 12, 0, 0);
      final prefs = _InMemoryTimerPrefsService(defaultSeconds: 60);
      final platform = _FakeRestTimerPlatformService();
      final permissions = _FakeNotificationPermissionService(
        status: NotificationPermissionStatus.denied,
        requestResult: NotificationPermissionStatus.granted,
      );

      final controller = RestTimerController(
        prefsService: prefs,
        platformService: platform,
        permissionService: permissions,
        nowProvider: () => fakeNow,
      );

      await controller.initialize();
      await controller.startOrPause();
      expect(platform.lastScheduledShowNotification, false);

      final enabledResult = await controller.setNotificationsEnabled(true);
      expect(enabledResult, NotificationToggleResult.enabled);
      expect(controller.state.notificationsEnabled, true);
      expect(platform.scheduleCalls, 2);
      expect(platform.lastScheduledShowNotification, true);

      final disabledResult = await controller.setNotificationsEnabled(false);
      expect(disabledResult, NotificationToggleResult.disabled);
      expect(controller.state.notificationsEnabled, false);
      expect(platform.lastScheduledShowNotification, false);

      controller.dispose();
      platform.dispose();
    },
  );

  testWidgets(
    'CountdownTimerWidget shows stop vibration control without overflow in narrow header row',
    (WidgetTester tester) async {
      DateTime fakeNow = DateTime.utc(2026, 1, 1, 12, 0, 0);
      final prefs = _InMemoryTimerPrefsService(
        defaultSeconds: 60,
        notificationsEnabled: true,
      );
      final platform = _FakeRestTimerPlatformService();
      final permissions = _FakeNotificationPermissionService(
        status: NotificationPermissionStatus.granted,
      );

      final controller = RestTimerController(
        prefsService: prefs,
        platformService: platform,
        permissionService: permissions,
        nowProvider: () => fakeNow,
      );

      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('00:01:04'),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: CountdownTimerWidget(controller: controller),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('01:00'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Simulate native alarm firing while backgrounded.
      platform.emitNativeState(
        const RestTimerNativeSnapshot(
          isVibrating: true,
          lastHandledEndTimeMs: 1000,
        ),
      );
      await controller.startOrPause();
      fakeNow = fakeNow.add(const Duration(seconds: 65));
      await controller.onAppResumed();
      await tester.pump();

      expect(find.text('Detener vibración'), findsOneWidget);
      expect(find.byIcon(Icons.stop_circle), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.stop_circle));
      await tester.pump();

      expect(controller.state.isVibrating, false);
      expect(find.text('Detener vibración'), findsNothing);

      controller.dispose();
      platform.dispose();
    },
  );

  testWidgets(
    'CountdownTimerWidget automatically stops vibration state after 3 seconds',
    (WidgetTester tester) async {
      DateTime fakeNow = DateTime.utc(2026, 1, 1, 12, 0, 0);
      final prefs = _InMemoryTimerPrefsService(
        defaultSeconds: 5,
        notificationsEnabled: true,
      );
      final platform = _FakeRestTimerPlatformService();
      final permissions = _FakeNotificationPermissionService(
        status: NotificationPermissionStatus.granted,
      );

      final controller = RestTimerController(
        prefsService: prefs,
        platformService: platform,
        permissionService: permissions,
        nowProvider: () => fakeNow,
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          home: Scaffold(
            body: CountdownTimerWidget(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await controller.startOrPause();
      fakeNow = fakeNow.add(const Duration(seconds: 6));
      await controller.onAppResumed();
      await tester.pump();

      expect(controller.state.isVibrating, true);
      expect(find.text('Detener vibración'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump();

      expect(controller.state.isVibrating, false);
      expect(find.text('Detener vibración'), findsNothing);

      controller.dispose();
      platform.dispose();
    },
  );

  test('CountdownTimerWidget.lerpProgressColor transitions continuously without abrupt steps', () {
    final full = CountdownTimerWidget.lerpProgressColor(1.0);
    final midHigh = CountdownTimerWidget.lerpProgressColor(0.80);
    final limeStop = CountdownTimerWidget.lerpProgressColor(0.65);
    final midAmber = CountdownTimerWidget.lerpProgressColor(0.50);
    final amberStop = CountdownTimerWidget.lerpProgressColor(0.35);
    final midOrange = CountdownTimerWidget.lerpProgressColor(0.25);
    final orangeStop = CountdownTimerWidget.lerpProgressColor(0.15);
    final lowRedOrange = CountdownTimerWidget.lerpProgressColor(0.075);
    final zero = CountdownTimerWidget.lerpProgressColor(0.0);

    expect(full.toARGB32(), Colors.green.toARGB32());
    expect(limeStop.toARGB32(), Colors.lime.toARGB32());
    expect(amberStop.toARGB32(), Colors.amber.toARGB32());
    expect(orangeStop.toARGB32(), Colors.orange.toARGB32());
    expect(zero.toARGB32(), Colors.red.toARGB32());

    expect(midHigh.toARGB32(), isNot(equals(full.toARGB32())));
    expect(midHigh.toARGB32(), isNot(equals(limeStop.toARGB32())));
    expect(midAmber.toARGB32(), isNot(equals(limeStop.toARGB32())));
    expect(midAmber.toARGB32(), isNot(equals(amberStop.toARGB32())));
    expect(midOrange.toARGB32(), isNot(equals(amberStop.toARGB32())));
    expect(midOrange.toARGB32(), isNot(equals(orangeStop.toARGB32())));
    expect(lowRedOrange.toARGB32(), isNot(equals(orangeStop.toARGB32())));
    expect(lowRedOrange.toARGB32(), isNot(equals(zero.toARGB32())));
  });

  testWidgets(
    'Settings uses timer wording and notification switch handles permanent denial',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'preferred_weight_unit': 'kg'});
      final prefs = _InMemoryTimerPrefsService();
      final platform = _FakeRestTimerPlatformService();
      final permissions = _FakeNotificationPermissionService(
        status: NotificationPermissionStatus.denied,
        requestResult: NotificationPermissionStatus.permanentlyDenied,
      );

      final controller = RestTimerController(
        prefsService: prefs,
        platformService: platform,
        permissionService: permissions,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemes.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          home: Settings(
            onLocaleChange: (_) {},
            timerController: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Avisar cuando finalice el temporizador'), findsOneWidget);
      final l10n = AppLocalizations.of(tester.element(find.byType(Settings)));
      expect(l10n.timer_notification_title, '¡Temporizador terminado!');
      expect(
        l10n.timer_notification_body,
        'El temporizador ha finalizado.',
      );
      expect(l10n.timer_restart_action, 'Reiniciar');

      final switchFinder = find.widgetWithText(
        SwitchListTile,
        l10n.settings_notifications_preference,
      );
      expect(switchFinder, findsOneWidget);
      expect(tester.widget<SwitchListTile>(switchFinder).value, false);

      // Tap when permanently denied -> opens Permission Required dialog.
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(find.text('Permiso Requerido'), findsOneWidget);
      expect(tester.widget<SwitchListTile>(switchFinder).value, false);

      await tester.tap(find.text('Abrir Configuración'));
      await tester.pumpAndSettle();
      expect(permissions.openedSettings, true);

      // Now grant permission and toggle ON cleanly.
      permissions.status = NotificationPermissionStatus.granted;
      permissions.requestResult = NotificationPermissionStatus.granted;

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      final updatedSwitch = tester.widget<SwitchListTile>(switchFinder);
      expect(updatedSwitch.value, true);
      expect(
        updatedSwitch.trackColor?.resolve({WidgetState.selected}),
        const Color(0xFFFFC107),
      );

      controller.dispose();
      platform.dispose();
    },
  );

  test(
    'RestTimerController syncs countdown when notification Restart action fires in foreground or background',
    () async {
      DateTime fakeNow = DateTime.utc(2026, 1, 1, 12, 0, 0);
      final prefs = _InMemoryTimerPrefsService(
        defaultSeconds: 90,
        notificationsEnabled: true,
      );
      final platform = _FakeRestTimerPlatformService();
      final permissions = _FakeNotificationPermissionService(
        status: NotificationPermissionStatus.granted,
      );

      final controller = RestTimerController(
        prefsService: prefs,
        platformService: platform,
        permissionService: permissions,
        nowProvider: () => fakeNow,
      );

      await controller.initialize();
      expect(platform.syncedDefaultDurationSeconds, 90);

      await controller.startOrPause();
      expect(platform.lastScheduledDurationSeconds, 90);
      final int firstEndMs = platform.lastScheduledEndTimeMs!;

      // Background completion followed by tapping "Restart" in notification at 95s.
      fakeNow = fakeNow.add(const Duration(seconds: 95));
      final int restartedEndMs =
          fakeNow.add(const Duration(seconds: 90)).millisecondsSinceEpoch;
      platform.nativeState = RestTimerNativeSnapshot(
        isVibrating: false,
        scheduledEndTimeMs: restartedEndMs,
        lastHandledEndTimeMs: firstEndMs,
      );

      // User returns 20s later: must follow restartedEndMs (70s left), not stale firstEndMs.
      fakeNow = fakeNow.add(const Duration(seconds: 20));
      await controller.onAppResumed();

      expect(controller.state.isRunning, true);
      expect(controller.state.isVibrating, false);
      expect(controller.state.remainingSeconds, 70);
      expect(controller.state.endTimeEpochMs, restartedEndMs);
      expect(prefs.endTimeEpochMs, restartedEndMs);

      // Now test native Restart broadcast arriving while app is in foreground.
      fakeNow = fakeNow.add(const Duration(seconds: 75));
      platform.emitNativeState(
        RestTimerNativeSnapshot(
          isVibrating: true,
          scheduledEndTimeMs: null,
          lastHandledEndTimeMs: restartedEndMs,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.state.isRunning, false);
      expect(controller.state.isVibrating, true);

      final int thirdEndMs =
          fakeNow.add(const Duration(seconds: 90)).millisecondsSinceEpoch;
      platform.emitNativeState(
        RestTimerNativeSnapshot(
          isVibrating: false,
          scheduledEndTimeMs: thirdEndMs,
          lastHandledEndTimeMs: restartedEndMs,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.state.isRunning, true);
      expect(controller.state.isVibrating, false);
      expect(controller.state.remainingSeconds, 90);
      expect(controller.state.endTimeEpochMs, thirdEndMs);

      controller.dispose();
      platform.dispose();
    },
  );

  testWidgets(
    'TrainingScreen stops and resets active rest timer when finishing and saving workout',
    (WidgetTester tester) async {
      DateTime fakeNow = DateTime.utc(2026, 1, 1, 12, 0, 0);
      final prefs = _InMemoryTimerPrefsService(
        defaultSeconds: 90,
        notificationsEnabled: true,
      );
      final platform = _FakeRestTimerPlatformService();
      final permissions = _FakeNotificationPermissionService(
        status: NotificationPermissionStatus.granted,
      );
      final controller = RestTimerController(
        prefsService: prefs,
        platformService: platform,
        permissionService: permissions,
        nowProvider: () => fakeNow,
      );

      bool didSaveCallback = false;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TrainingScreen(
                        templateName: 'Rutina Test',
                        initialExercises: const [
                          {
                            'id': 1,
                            'name': 'Bench Press',
                            'series': '1',
                            'reps': ['10'],
                            'weight': '50',
                            'weightUnit': 'kg',
                            'notes': '',
                            'is_predefined': 1,
                            'original_id': 0,
                          },
                        ],
                        timerController: controller,
                        loadCategories: () async => [],
                        onSaveSession: (_, __, ___, ____) async {
                          didSaveCallback = true;
                        },
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Start countdown timer inside TrainingScreen.
      await tester.tap(find.byIcon(Icons.play_arrow));
      await tester.pump();

      expect(controller.state.isRunning, true);
      expect(prefs.endTimeEpochMs, isNotNull);
      final int cancelCallsBeforeFinish = platform.cancelCalls;
      final int stopCallsBeforeFinish = platform.stopVibrationCalls;

      // Tap "Terminar y Guardar Entrenamiento" -> confirm "Sí, Guardar".
      await tester.tap(find.text('Terminar y Guardar Entrenamiento'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sí, Guardar'));
      await tester.pumpAndSettle();

      expect(didSaveCallback, true);
      expect(TrainingScreen.isTrainingInProgress, false);
      expect(controller.state.isRunning, false);
      expect(controller.state.isVibrating, false);
      expect(controller.state.remainingSeconds, 90);
      expect(prefs.endTimeEpochMs, isNull);
      expect(platform.cancelCalls, greaterThan(cancelCallsBeforeFinish));
      expect(platform.stopVibrationCalls, greaterThan(stopCallsBeforeFinish));

      controller.dispose();
      platform.dispose();
    },
  );
}
