import 'package:flutter/material.dart';
import '../utils/duration_formatter.dart';

class StopwatchWidget extends StatelessWidget {
  final Duration elapsed;

  const StopwatchWidget({
    Key? key,
    required this.elapsed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        DurationFormatter.formatHoursMinutesSeconds(elapsed),
        style: TextStyle(
          fontSize: 18,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontFamily: 'monospace',
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
