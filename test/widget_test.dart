import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym/main.dart';
import 'package:gym/training_screen.dart';
import 'package:gym/widgets/app_bottom_nav_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('HomeScreen shows localized Spanish empty state and navigation', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'user_preferred_language': 'es'});

    await tester.pumpWidget(
      MyApp(
        loadTemplates: () async => [],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Diario de Gimnasio'), findsOneWidget);
    expect(find.text('Iniciar Entrenamiento'), findsOneWidget);
    expect(find.text('Plantillas'), findsOneWidget);
    expect(
      find.text(
        'No hay plantillas guardadas.\n¡Crea una nueva o guarda un entrenamiento!',
      ),
      findsOneWidget,
    );
    expect(find.text('Chat AI'), findsOneWidget);
    expect(find.text('Calendario'), findsOneWidget);
    expect(find.text('Diario'), findsOneWidget);
    expect(find.text('Tips y Extras'), findsOneWidget);
    expect(find.text('Configuración'), findsOneWidget);
  });

  testWidgets('HomeScreen renders localized predefined templates', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'user_preferred_language': 'en'});

    await tester.pumpWidget(
      MyApp(
        loadTemplates: () async => [
          {
            'id': 1,
            'name': 'Push Routine',
            'template_key': 'Push_Routine',
            'user_renamed': 0,
          },
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gym Diary'), findsOneWidget);
    expect(find.text('Chest, Shoulder, and Triceps Push'), findsOneWidget);
    expect(
      find.text('No saved templates.\nCreate a new one or save a workout!'),
      findsNothing,
    );
  });

  testWidgets(
    'ExerciseDataDialog saves cleanly if closed before async unit prefs finish',
    (WidgetTester tester) async {
      final completer = Completer<String?>();
      Map<String, dynamic>? savedExercise;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: ExerciseDataDialog(
              exercise: {
                'name': 'Bench Press',
                'series': '1',
                'reps': ['10'],
                'weight': '100',
                'weightUnit': '',
                'notes': '',
                'is_predefined': 1,
                'original_id': 0,
              },
              onDataUpdated: (updated) => savedExercise = updated,
              onExerciseDefinitionChanged: () {},
              loadPreferredUnit: () => completer.future,
            ),
          ),
        ),
      );

      // Tap close while loadPreferredUnit is still unresolved (would previously throw LateInitializationError).
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();

      expect(savedExercise, isNotNull);
      expect(savedExercise!['weightUnit'], 'lb');

      // Completing after dialog disposal must also not throw.
      completer.complete('kg');
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'MainNavigationShell keeps AppBottomNavBar mounted with fixed bounds across tabs',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'user_preferred_language': 'es'});
      await tester.binding.setSurfaceSize(const Size(340, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MyApp(
          loadTemplates: () async => [],
        ),
      );
      await tester.pumpAndSettle();

      final Element navElementBefore =
          tester.element(find.byType(AppBottomNavBar));
      final Rect navRectBefore = tester.getRect(find.byType(AppBottomNavBar));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Tips y Extras'));
      await tester.pumpAndSettle();
      expect(
        identical(navElementBefore, tester.element(find.byType(AppBottomNavBar))),
        isTrue,
      );
      expect(tester.getRect(find.byType(AppBottomNavBar)), navRectBefore);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Configuración'));
      await tester.pumpAndSettle();
      expect(
        identical(navElementBefore, tester.element(find.byType(AppBottomNavBar))),
        isTrue,
      );
      expect(tester.getRect(find.byType(AppBottomNavBar)), navRectBefore);
      expect(find.text('Notificaciones del temporizador'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Diario'));
      await tester.pumpAndSettle();
      expect(
        identical(navElementBefore, tester.element(find.byType(AppBottomNavBar))),
        isTrue,
      );
      expect(tester.getRect(find.byType(AppBottomNavBar)), navRectBefore);
    },
  );

  testWidgets(
    'Starting training keeps AppBottomNavBar fixed at identical bounds and icon baseline',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'user_preferred_language': 'es'});
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() {
        TrainingScreen.isTrainingInProgress = false;
        tester.binding.setSurfaceSize(null);
      });

      await tester.pumpWidget(
        MyApp(
          loadTemplates: () async => [],
        ),
      );
      await tester.pumpAndSettle();

      final Rect homeNavRect = tester.getRect(find.byType(AppBottomNavBar));
      final double homeIconTop =
          tester.getTopLeft(find.byIcon(Icons.home_rounded)).dy;

      await tester.tap(find.text('Iniciar Entrenamiento'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(TrainingScreen), findsOneWidget);
      expect(tester.getRect(find.byType(AppBottomNavBar)), homeNavRect);
      expect(
        tester.getTopLeft(find.byIcon(Icons.fitness_center)).dy,
        homeIconTop,
      );
      expect(
        tester.getTopLeft(find.byIcon(Icons.auto_awesome)).dy,
        homeIconTop,
      );

      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(AppBottomNavBar)), homeNavRect);
      expect(tester.takeException(), isNull);

      // Exit empty TrainingScreen back to HomeScreen to dispose its periodic timer cleanly.
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.getRect(find.byType(AppBottomNavBar)), homeNavRect);
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tester.getRect(find.byType(AppBottomNavBar)), homeNavRect);
    },
  );

  testWidgets(
    'AppBars use uniform dark yellow background, centered titles, and back button only on TrainingScreen',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'user_preferred_language': 'es'});
      addTearDown(() => TrainingScreen.isTrainingInProgress = false);

      await tester.pumpWidget(
        MyApp(
          loadTemplates: () async => [],
        ),
      );
      await tester.pumpAndSettle();

      // Theme checks: dark yellow colorAppBar without M3 scroll tint changes.
      final theme = Theme.of(tester.element(find.byType(HomeScreen)));
      expect(theme.appBarTheme.backgroundColor, colorAppBar);
      expect(theme.appBarTheme.scrolledUnderElevation, 0);
      expect(theme.appBarTheme.surfaceTintColor, Colors.transparent);
      expect(theme.appBarTheme.centerTitle, true);
      expect(find.byIcon(Icons.arrow_back), findsNothing);
      expect(find.byType(BackButton), findsNothing);

      // Open TrainingScreen -> back button MUST be visible.
      await tester.tap(find.text('Iniciar Entrenamiento'));
      await tester.pumpAndSettle();
      expect(find.byType(TrainingScreen), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);

      // Navigate to Tips y Extras while training -> NO back arrow should appear.
      await tester.tap(find.text('Tips y Extras'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back), findsNothing);
      expect(find.byType(BackButton), findsNothing);
      expect(tester.widget<AppBar>(find.byType(AppBar)).centerTitle, true);

      // Navigate to Configuración while training -> NO back arrow should appear.
      await tester.tap(find.text('Configuración'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back), findsNothing);
      expect(find.byType(BackButton), findsNothing);
      expect(tester.widget<AppBar>(find.byType(AppBar)).centerTitle, true);

      // Return to TrainingScreen and close it cleanly so periodic timer disposes.
      await tester.tap(find.text('Entrenamiento'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'ExerciseOverlay places add exercise button at top-right and close button at bottom',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    builder: (_) => Dialog(
                      child: ExerciseOverlay(
                        getAvailableExercises: () async => const [],
                        availableExercises: const [
                          {
                            'id': 1,
                            'name': 'Bench Press',
                            'category': 'Chest',
                            'muscle_group': 'Chest',
                            'is_predefined': 1,
                            'original_id': 0,
                            'isManual': false,
                          },
                        ],
                        selectedExercisesForCheckboxes: const [],
                        onExerciseChecked: (_) {},
                        onExerciseUnchecked: (_) {},
                        onNewExercise: (_) {},
                      ),
                    ),
                  );
                },
                child: const Text('Open Modal'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Modal'));
      await tester.pumpAndSettle();

      final addButtonFinder = find.byIcon(Icons.add);
      final closeButtonFinder = find.text('Cerrar');

      expect(addButtonFinder, findsOneWidget);
      expect(closeButtonFinder, findsOneWidget);
      expect(
        tester.getTopLeft(addButtonFinder).dy <
            tester.getTopLeft(closeButtonFinder).dy,
        isTrue,
      );

      // Tap top-right + button -> opens NewExerciseDialog.
      await tester.tap(addButtonFinder);
      await tester.pumpAndSettle();
      expect(find.byType(NewExerciseDialog), findsOneWidget);

      // Close NewExerciseDialog, then close ExerciseOverlay via bottom button.
      await tester.tap(
        find.descendant(
          of: find.byType(NewExerciseDialog),
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NewExerciseDialog), findsNothing);

      await tester.tap(closeButtonFinder);
      await tester.pumpAndSettle();
      expect(find.byType(ExerciseOverlay), findsNothing);
    },
  );
}
