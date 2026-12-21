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
}
