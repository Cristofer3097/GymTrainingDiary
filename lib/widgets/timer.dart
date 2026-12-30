import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../controllers/rest_timer_controller.dart';
import '../models/rest_timer_state.dart';
import '../utils/duration_formatter.dart';

/// Rest countdown timer View observing [RestTimerController] (MVC).
/// Resynchronizes against wall-clock time across app switches / backgrounding
/// and provides direct UI controls to stop vibration when finished.
class CountdownTimerWidget extends StatefulWidget {
  final RestTimerController? controller;

  const CountdownTimerWidget({super.key, this.controller});

  /// Continuous multi-stop gradient from green (full) through lime, amber, and
  /// orange down to red (near zero) with no abrupt color jumps.
  static Color lerpProgressColor(double ratio) {
    final double clamped = ratio.clamp(0.0, 1.0);
    if (clamped >= 0.65) {
      return Color.lerp(Colors.lime, Colors.green, (clamped - 0.65) / 0.35)!;
    } else if (clamped >= 0.35) {
      return Color.lerp(Colors.amber, Colors.lime, (clamped - 0.35) / 0.30)!;
    } else if (clamped >= 0.15) {
      return Color.lerp(Colors.orange, Colors.amber, (clamped - 0.15) / 0.20)!;
    } else {
      return Color.lerp(Colors.red, Colors.orange, clamped / 0.15)!;
    }
  }

  @override
  State<CountdownTimerWidget> createState() => _CountdownTimerWidgetState();
}

class _CountdownTimerWidgetState extends State<CountdownTimerWidget>
    with WidgetsBindingObserver {
  RestTimerController get _controller =>
      widget.controller ?? RestTimerController.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_controller.initialize());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final l10n = AppLocalizations.of(context);
    _controller.updateNotificationMessages(
      TimerNotificationMessages(
        title: l10n.timer_notification_title,
        body: l10n.timer_notification_body,
        stopActionLabel: l10n.timer_stop_vibration,
        restartActionLabel: l10n.timer_restart_action,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_controller.onAppResumed());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Color _getTimerColor(BuildContext context, RestTimerState state) {
    if (state.isVibrating) {
      return Colors.redAccent;
    }
    if (!state.isRunning && state.remainingSeconds == state.initialSeconds) {
      return Theme.of(context).primaryColor;
    }

    return CountdownTimerWidget.lerpProgressColor(state.progressRatio);
  }

  Future<void> _showConfigDialog() async {
    final l10n = AppLocalizations.of(context);
    Duration tempDuration =
        Duration(seconds: _controller.state.initialSeconds);

    final int? selectedSeconds = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        final dialogTheme = Theme.of(dialogContext);
        return AlertDialog(
          backgroundColor: dialogTheme.dialogTheme.backgroundColor ??
              dialogTheme.colorScheme.surface,
          title: Text(
            l10n.timer_config,
            style: TextStyle(color: dialogTheme.colorScheme.onSurface),
          ),
          content: SizedBox(
            height: 200,
            width: double.maxFinite,
            child: CupertinoTheme(
              data: CupertinoThemeData(
                brightness: dialogTheme.brightness,
              ),
              child: CupertinoTimerPicker(
                mode: CupertinoTimerPickerMode.ms,
                initialTimerDuration: tempDuration,
                onTimerDurationChanged: (Duration newDuration) {
                  if (newDuration.inSeconds > 0) {
                    tempDuration = newDuration;
                  }
                },
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                l10n.cancel,
                style: TextStyle(
                  color: dialogTheme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: dialogTheme.primaryColor,
                foregroundColor: dialogTheme.colorScheme.onPrimary,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, tempDuration.inSeconds),
              child: Text(l10n.save),
            ),
          ],
        );
      },
    );

    if (!mounted || selectedSeconds == null || selectedSeconds <= 0) return;
    await _controller.updateDefaultSeconds(selectedSeconds);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final RestTimerState state = _controller.state;
        final Color timerColor = _getTimerColor(context, state);

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8.0, bottom: 4.0),
              child: state.isVibrating
                  ? InkWell(
                      onTap: _controller.stopVibration,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.redAccent, width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.notifications_off,
                              size: 12,
                              color: Colors.redAccent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.timer_stop_vibration,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.redAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Text(
                      l10n.timer,
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.replay, size: 20),
                  color: Colors.grey,
                  padding: const EdgeInsets.all(4.0),
                  constraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 34,
                  ),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: _controller.reset,
                ),
                if (state.isVibrating)
                  IconButton(
                    icon: const Icon(Icons.stop_circle, size: 24),
                    color: Colors.redAccent,
                    padding: const EdgeInsets.all(4.0),
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    tooltip: l10n.timer_stop_vibration,
                    onPressed: _controller.stopVibration,
                  )
                else
                  IconButton(
                    icon: Icon(
                      state.isRunning ? Icons.pause : Icons.play_arrow,
                      size: 24,
                    ),
                    color: theme.primaryColor,
                    padding: const EdgeInsets.all(4.0),
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: _controller.startOrPause,
                  ),
                IconButton(
                  icon: const Icon(Icons.timer_outlined, size: 20),
                  color: Colors.grey,
                  padding: const EdgeInsets.all(4.0),
                  constraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 34,
                  ),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: _showConfigDialog,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: timerColor),
                    duration: state.isVibrating
                        ? const Duration(milliseconds: 200)
                        : const Duration(milliseconds: 850),
                    curve: Curves.linear,
                    builder: (context, animatedColor, _) {
                      final Color displayColor = animatedColor ?? timerColor;
                      return InkWell(
                        onTap: state.isVibrating
                            ? _controller.stopVibration
                            : null,
                        borderRadius: BorderRadius.circular(6.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12.0,
                            vertical: 8.0,
                          ),
                          decoration: BoxDecoration(
                            gradient: (state.isRunning || state.isVibrating)
                                ? LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      displayColor.withValues(
                                        alpha: state.isVibrating ? 0.24 : 0.14,
                                      ),
                                      displayColor.withValues(
                                        alpha: state.isVibrating ? 0.12 : 0.04,
                                      ),
                                    ],
                                  )
                                : null,
                            border: Border.all(
                              color: displayColor,
                              width: 2.0,
                            ),
                            borderRadius: BorderRadius.circular(6.0),
                          ),
                          child: Text(
                            DurationFormatter.formatCountdown(
                              Duration(seconds: state.remainingSeconds),
                            ),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: displayColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
