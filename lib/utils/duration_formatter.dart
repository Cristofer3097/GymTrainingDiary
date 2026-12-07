/// Pure formatting helpers for workout durations and rest timers.
class DurationFormatter {
  const DurationFormatter._();

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');

  /// Formats [duration] as `HH:MM:SS`.
  static String formatHoursMinutesSeconds(Duration duration) {
    final String hours = _twoDigits(duration.inHours);
    final String minutes = _twoDigits(duration.inMinutes.remainder(60));
    final String seconds = _twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  /// Formats nullable [totalSeconds] as `HH:MM:SS`, or `--:--:--` when null or negative.
  static String formatOptionalSeconds(int? totalSeconds) {
    if (totalSeconds == null || totalSeconds < 0) {
      return '--:--:--';
    }
    return formatHoursMinutesSeconds(Duration(seconds: totalSeconds));
  }

  /// Formats a countdown [duration] as `HH:MM:SS` when >= 1 hour, else `MM:SS`.
  static String formatCountdown(Duration duration) {
    if (duration.inHours > 0) {
      return formatHoursMinutesSeconds(duration);
    }
    final String minutes = _twoDigits(duration.inMinutes.remainder(60));
    final String seconds = _twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }
}
