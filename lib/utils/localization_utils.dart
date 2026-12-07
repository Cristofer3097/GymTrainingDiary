import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// Canonical muscle group keys shared between exercise filtering and creation.
const List<String> canonicalMuscleGroupKeys = [
  'Chest',
  'Quadriceps',
  'Back',
  'Biceps',
  'Triceps',
  'Shoulders',
  'Trapeze',
  'Glutes',
  'Hamstrings',
  'Calves',
  'Forearm',
  'Abs',
  'Other',
];

typedef _ExerciseLocalization = ({String name, String description});

/// Single source of truth mapping predefined exercise `original_id` (0..75)
/// to its localized name and description.
final Map<int, _ExerciseLocalization Function(AppLocalizations)>
    _predefinedExerciseLocalizations = {
  0: (l10n) => (name: l10n.exercise_0_name, description: l10n.exercise_0_description),
  1: (l10n) => (name: l10n.exercise_1_name, description: l10n.exercise_1_description),
  2: (l10n) => (name: l10n.exercise_2_name, description: l10n.exercise_2_description),
  3: (l10n) => (name: l10n.exercise_3_name, description: l10n.exercise_3_description),
  4: (l10n) => (name: l10n.exercise_4_name, description: l10n.exercise_4_description),
  5: (l10n) => (name: l10n.exercise_5_name, description: l10n.exercise_5_description),
  6: (l10n) => (name: l10n.exercise_6_name, description: l10n.exercise_6_description),
  7: (l10n) => (name: l10n.exercise_7_name, description: l10n.exercise_7_description),
  8: (l10n) => (name: l10n.exercise_8_name, description: l10n.exercise_8_description),
  9: (l10n) => (name: l10n.exercise_9_name, description: l10n.exercise_9_description),
  10: (l10n) => (name: l10n.exercise_10_name, description: l10n.exercise_10_description),
  11: (l10n) => (name: l10n.exercise_11_name, description: l10n.exercise_11_description),
  12: (l10n) => (name: l10n.exercise_12_name, description: l10n.exercise_12_description),
  13: (l10n) => (name: l10n.exercise_13_name, description: l10n.exercise_13_description),
  14: (l10n) => (name: l10n.exercise_14_name, description: l10n.exercise_14_description),
  15: (l10n) => (name: l10n.exercise_15_name, description: l10n.exercise_15_description),
  16: (l10n) => (name: l10n.exercise_16_name, description: l10n.exercise_16_description),
  17: (l10n) => (name: l10n.exercise_17_name, description: l10n.exercise_17_description),
  18: (l10n) => (name: l10n.exercise_18_name, description: l10n.exercise_18_description),
  19: (l10n) => (name: l10n.exercise_19_name, description: l10n.exercise_19_description),
  20: (l10n) => (name: l10n.exercise_20_name, description: l10n.exercise_20_description),
  21: (l10n) => (name: l10n.exercise_21_name, description: l10n.exercise_21_description),
  22: (l10n) => (name: l10n.exercise_22_name, description: l10n.exercise_22_description),
  23: (l10n) => (name: l10n.exercise_23_name, description: l10n.exercise_23_description),
  24: (l10n) => (name: l10n.exercise_24_name, description: l10n.exercise_24_description),
  25: (l10n) => (name: l10n.exercise_25_name, description: l10n.exercise_25_description),
  26: (l10n) => (name: l10n.exercise_26_name, description: l10n.exercise_26_description),
  27: (l10n) => (name: l10n.exercise_27_name, description: l10n.exercise_27_description),
  28: (l10n) => (name: l10n.exercise_28_name, description: l10n.exercise_28_description),
  29: (l10n) => (name: l10n.exercise_29_name, description: l10n.exercise_29_description),
  30: (l10n) => (name: l10n.exercise_30_name, description: l10n.exercise_30_description),
  31: (l10n) => (name: l10n.exercise_31_name, description: l10n.exercise_31_description),
  32: (l10n) => (name: l10n.exercise_32_name, description: l10n.exercise_32_description),
  33: (l10n) => (name: l10n.exercise_33_name, description: l10n.exercise_33_description),
  34: (l10n) => (name: l10n.exercise_34_name, description: l10n.exercise_34_description),
  35: (l10n) => (name: l10n.exercise_35_name, description: l10n.exercise_35_description),
  36: (l10n) => (name: l10n.exercise_36_name, description: l10n.exercise_36_description),
  37: (l10n) => (name: l10n.exercise_37_name, description: l10n.exercise_37_description),
  38: (l10n) => (name: l10n.exercise_38_name, description: l10n.exercise_38_description),
  39: (l10n) => (name: l10n.exercise_39_name, description: l10n.exercise_39_description),
  40: (l10n) => (name: l10n.exercise_40_name, description: l10n.exercise_40_description),
  41: (l10n) => (name: l10n.exercise_41_name, description: l10n.exercise_41_description),
  42: (l10n) => (name: l10n.exercise_42_name, description: l10n.exercise_42_description),
  43: (l10n) => (name: l10n.exercise_43_name, description: l10n.exercise_43_description),
  44: (l10n) => (name: l10n.exercise_44_name, description: l10n.exercise_44_description),
  45: (l10n) => (name: l10n.exercise_45_name, description: l10n.exercise_45_description),
  46: (l10n) => (name: l10n.exercise_46_name, description: l10n.exercise_46_description),
  47: (l10n) => (name: l10n.exercise_47_name, description: l10n.exercise_47_description),
  48: (l10n) => (name: l10n.exercise_48_name, description: l10n.exercise_48_description),
  49: (l10n) => (name: l10n.exercise_49_name, description: l10n.exercise_49_description),
  50: (l10n) => (name: l10n.exercise_50_name, description: l10n.exercise_50_description),
  51: (l10n) => (name: l10n.exercise_51_name, description: l10n.exercise_51_description),
  52: (l10n) => (name: l10n.exercise_52_name, description: l10n.exercise_52_description),
  53: (l10n) => (name: l10n.exercise_53_name, description: l10n.exercise_53_description),
  54: (l10n) => (name: l10n.exercise_54_name, description: l10n.exercise_54_description),
  55: (l10n) => (name: l10n.exercise_55_name, description: l10n.exercise_55_description),
  56: (l10n) => (name: l10n.exercise_56_name, description: l10n.exercise_56_description),
  57: (l10n) => (name: l10n.exercise_57_name, description: l10n.exercise_57_description),
  58: (l10n) => (name: l10n.exercise_58_name, description: l10n.exercise_58_description),
  59: (l10n) => (name: l10n.exercise_59_name, description: l10n.exercise_59_description),
  60: (l10n) => (name: l10n.exercise_60_name, description: l10n.exercise_60_description),
  61: (l10n) => (name: l10n.exercise_61_name, description: l10n.exercise_61_description),
  62: (l10n) => (name: l10n.exercise_62_name, description: l10n.exercise_62_description),
  63: (l10n) => (name: l10n.exercise_63_name, description: l10n.exercise_63_description),
  64: (l10n) => (name: l10n.exercise_64_name, description: l10n.exercise_64_description),
  65: (l10n) => (name: l10n.exercise_65_name, description: l10n.exercise_65_description),
  66: (l10n) => (name: l10n.exercise_66_name, description: l10n.exercise_66_description),
  67: (l10n) => (name: l10n.exercise_67_name, description: l10n.exercise_67_description),
  68: (l10n) => (name: l10n.exercise_68_name, description: l10n.exercise_68_description),
  69: (l10n) => (name: l10n.exercise_69_name, description: l10n.exercise_69_description),
  70: (l10n) => (name: l10n.exercise_70_name, description: l10n.exercise_70_description),
  71: (l10n) => (name: l10n.exercise_71_name, description: l10n.exercise_71_description),
  72: (l10n) => (name: l10n.exercise_72_name, description: l10n.exercise_72_description),
  73: (l10n) => (name: l10n.exercise_73_name, description: l10n.exercise_73_description),
  74: (l10n) => (name: l10n.exercise_74_name, description: l10n.exercise_74_description),
  75: (l10n) => (name: l10n.exercise_75_name, description: l10n.exercise_75_description),
};

final Map<String, String Function(AppLocalizations)> _categoryLocalizations = {
  'Chest': (l10n) => l10n.category_chest,
  'Back': (l10n) => l10n.category_back,
  'Quadriceps': (l10n) => l10n.category_legs,
  'Biceps': (l10n) => l10n.category_Biceps,
  'Triceps': (l10n) => l10n.category_Triceps,
  'Shoulders': (l10n) => l10n.category_shoulders,
  'Trapeze': (l10n) => l10n.category_trapeze,
  'Glutes': (l10n) => l10n.category_glutes,
  'Hamstrings': (l10n) => l10n.category_Hamstrings,
  'Calves': (l10n) => l10n.category_calves,
  'Forearm': (l10n) => l10n.category_forearm,
  'Abs': (l10n) => l10n.category_abs,
  'Other': (l10n) => l10n.category_other,
};

_ExerciseLocalization? _resolvePredefinedExercise(
  BuildContext context,
  Map<String, dynamic> exercise,
) {
  if (exercise['is_predefined'] != 1 || exercise['original_id'] == null) {
    return null;
  }
  final int? originalId = exercise['original_id'] as int?;
  if (originalId == null) return null;
  final resolver = _predefinedExerciseLocalizations[originalId];
  if (resolver == null) return null;
  return resolver(AppLocalizations.of(context));
}

String getLocalizedExerciseName(BuildContext context, Map<String, dynamic> exercise) {
  final localized = _resolvePredefinedExercise(context, exercise);
  if (localized != null) {
    return localized.name;
  }

  if (exercise['is_predefined'] == 1 && exercise['original_id'] != null) {
    debugPrint(
      "Advertencia: ID de ejercicio predefinido '${exercise['original_id']}' no encontrado en getLocalizedExerciseName. Usando nombre de BD.",
    );
    return exercise['name']?.toString() ?? 'Unknown Exercise';
  }

  if (exercise['name']?.toString().trim().isNotEmpty ?? false) {
    return exercise['name'].toString();
  }
  if (exercise['exercise_name']?.toString().trim().isNotEmpty ?? false) {
    return exercise['exercise_name'].toString();
  }
  return 'Exercise';
}

String getLocalizedExerciseDescription(
  BuildContext context,
  Map<String, dynamic> exercise,
) {
  final localized = _resolvePredefinedExercise(context, exercise);
  if (localized != null) {
    return localized.description;
  }

  if (exercise['is_predefined'] == 1 && exercise['original_id'] != null) {
    debugPrint(
      "Advertencia: ID de ejercicio predefinido '${exercise['original_id']}' no encontrado en getLocalizedExerciseDescription. Usando descripción de BD.",
    );
  }
  return exercise['description']?.toString() ?? '';
}

String getLocalizedCategoryName(BuildContext context, String categoryKey) {
  final l10n = AppLocalizations.of(context);
  if (categoryKey.isEmpty) {
    return l10n.category_all;
  }
  final resolver = _categoryLocalizations[categoryKey];
  if (resolver != null) {
    return resolver(l10n);
  }
  debugPrint("Advertencia: Clave de categoría desconocida '$categoryKey' en getLocalizedCategoryName.");
  return categoryKey;
}

String getLocalizedTemplateName(BuildContext context, Map<String, dynamic> templateData) {
  if (templateData['user_renamed'] == 1) {
    return templateData['name']?.toString() ?? 'Plantilla';
  }
  final l10n = AppLocalizations.of(context);
  final String? templateKey = templateData['template_key'] as String?;
  final String templateNameFromDb =
      templateData['name'] as String? ?? 'Plantilla Desconocida';

  if (templateKey != null && templateKey.isNotEmpty) {
    switch (templateKey) {
      case 'Push_Routine':
        return l10n.predefined_template_Push_Routine;
      case 'pull_day':
        return l10n.predefined_template_pull_day;
      case 'leg_day_basic':
        return l10n.predefined_template_leg_day_basic_name;
      case 'complete_torso':
        return l10n.predefined_template_complete_torso;
      default:
        debugPrint("Advertencia: Clave de plantilla predefinida '$templateKey' no encontrada. Mostrando nombre de BD.");
        return templateNameFromDb;
    }
  }
  return templateNameFromDb;
}
