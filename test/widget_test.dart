import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym/main.dart';
import 'package:gym/training_screen.dart';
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
}
