import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// Displays an exercise log's sets, reps, weights, and optional notes in a table.
class ExerciseLogTable extends StatelessWidget {
  final Map<String, dynamic> log;
  final bool _useCalendarStyle;

  const ExerciseLogTable.calendar({
    super.key,
    required this.log,
  }) : _useCalendarStyle = true;

  const ExerciseLogTable.history({
    super.key,
    required this.log,
  }) : _useCalendarStyle = false;

  static List<String> _splitCsv(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString().trim()).toList();
    }
    return (raw?.toString() ?? '').split(',').map((e) => e.trim()).toList();
  }

  static String _resolveUnitForSet(List<String> units, int index) {
    if (index < units.length && units[index].isNotEmpty) {
      return units[index];
    }
    if (units.isNotEmpty && units[0].isNotEmpty) {
      return units[0];
    }
    return 'lb';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    final int seriesCount = int.tryParse(log['series']?.toString() ?? '0') ?? 0;
    final List<String> reps = _splitCsv(log['reps']);
    final List<String> weights = _splitCsv(log['weight']);
    final List<String> units = _splitCsv(log['weightUnit']);
    final String notes = log['notes']?.toString() ?? '';

    final Color headerBackground = _useCalendarStyle
        ? theme.colorScheme.onSurface.withValues(alpha: 0.08)
        : theme.colorScheme.onSurface.withValues(alpha: 0.08);

    final TextStyle headerTextStyle = _useCalendarStyle
        ? TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 12.5,
          )
        : TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          );

    final TextStyle cellTextStyle = _useCalendarStyle
        ? TextStyle(color: theme.colorScheme.onSurface, fontSize: 12.5)
        : TextStyle(color: theme.colorScheme.onSurface, fontSize: 13);

    final EdgeInsets headerPadding = _useCalendarStyle
        ? const EdgeInsets.symmetric(vertical: 7.0, horizontal: 5.0)
        : const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0);

    final EdgeInsets cellPadding = _useCalendarStyle
        ? const EdgeInsets.symmetric(vertical: 6.0, horizontal: 5.0)
        : const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0);

    final List<TableRow> rows = [
      TableRow(
        decoration: BoxDecoration(color: headerBackground),
        children: [
          Padding(
            padding: headerPadding,
            child: Text(l10n.serie, style: headerTextStyle, textAlign: TextAlign.center),
          ),
          Padding(
            padding: headerPadding,
            child: Text('Reps', style: headerTextStyle, textAlign: TextAlign.center),
          ),
          Padding(
            padding: headerPadding,
            child: Text(l10n.weight, style: headerTextStyle, textAlign: TextAlign.center),
          ),
        ],
      ),
    ];

    if (seriesCount > 0) {
      for (int i = 0; i < seriesCount; i++) {
        final String repCell = i < reps.length && reps[i].isNotEmpty ? reps[i] : '-';
        final String weightCell = i < weights.length && weights[i].isNotEmpty ? weights[i] : '-';
        final String unitForSet = _resolveUnitForSet(units, i);

        rows.add(
          TableRow(
            children: [
              Padding(
                padding: cellPadding,
                child: Text('${i + 1}', style: cellTextStyle, textAlign: TextAlign.center),
              ),
              Padding(
                padding: cellPadding,
                child: Text(repCell, style: cellTextStyle, textAlign: TextAlign.center),
              ),
              Padding(
                padding: cellPadding,
                child: Text(
                  '$weightCell $unitForSet',
                  style: cellTextStyle,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        );
      }
    } else {
      rows.add(
        TableRow(
          children: [
            Padding(
              padding: const EdgeInsets.all(6.0),
              child: Text('-', style: cellTextStyle, textAlign: TextAlign.center),
            ),
            Padding(
              padding: const EdgeInsets.all(6.0),
              child: Text('-', style: cellTextStyle, textAlign: TextAlign.center),
            ),
            Padding(
              padding: const EdgeInsets.all(6.0),
              child: Text('-', style: cellTextStyle, textAlign: TextAlign.center),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Table(
          border: TableBorder.all(color: theme.primaryColor, width: 1.0),
          columnWidths: const {
            0: FlexColumnWidth(0.8),
            1: FlexColumnWidth(1.2),
            2: FlexColumnWidth(1.8),
          },
          children: rows,
        ),
        if (notes.isNotEmpty) ...[
          const SizedBox(height: 6),
          Padding(
            padding: _useCalendarStyle
                ? const EdgeInsets.symmetric(horizontal: 4.0)
                : EdgeInsets.zero,
            child: Text(
              _useCalendarStyle
                  ? l10n.calendar_notes(notes)
                  : '${l10n.notes} $notes',
              style: _useCalendarStyle
                  ? TextStyle(
                      fontSize: 11.5,
                      fontStyle: FontStyle.italic,
                      color: theme.colorScheme.onSurfaceVariant,
                    )
                  : TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                    ),
            ),
          ),
        ],
      ],
    );
  }
}
