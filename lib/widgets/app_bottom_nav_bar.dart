// lib/widgets/app_bottom_nav_bar.dart

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import '../ai_screen.dart';
import '../calendar.dart';
import '../extras.dart';
import '../main.dart';
import '../settings.dart';
import '../training_screen.dart';

enum AppNavTab { ai, calendar, diary, tips, settings }

class AppBottomNavBar extends StatelessWidget {
  // Indica el nombre de ruta activo (usado cuando se navega fuera del shell).
  final String? activeRoute;

  // Indica el tab activo dentro del shell persistente de navegación principal.
  final AppNavTab? activeTab;

  // Callback opcional del shell persistente para cambiar de vista sin destruir el navbar.
  final ValueChanged<AppNavTab>? onTabSelected;

  const AppBottomNavBar({
    super.key,
    this.activeRoute,
    this.activeTab,
    this.onTabSelected,
  });

  /// Ruta sin animación de zoom/deslizamiento para que la barra inferior nunca parpadee ni salte.
  static PageRoute<T> buildInstantRoute<T>(Widget page, {String? name}) {
    return PageRouteBuilder<T>(
      settings: name != null ? RouteSettings(name: name) : null,
      pageBuilder: (_, __, ___) => page,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onPressed,
  }) {
    final theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color color = isActive
        ? (isDark ? Colors.white : theme.primaryColor)
        : (isDark ? theme.primaryColor : theme.colorScheme.onSurfaceVariant);

    return Expanded(
      child: TextButton(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: onPressed,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 3),
            SizedBox(
              height: 16,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 12, color: color),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final myAppState = context.findAncestorStateOfType<MyAppState>();
    final bool isTrainingInProgress = TrainingScreen.isTrainingInProgress;

    void navigateTab(AppNavTab tab, Widget Function() pageBuilder) {
      if (onTabSelected != null && !isTrainingInProgress) {
        if (activeTab == tab) return;
        onTabSelected!(tab);
        return;
      }

      if (isTrainingInProgress) {
        final route = buildInstantRoute<void>(pageBuilder());
        // Si ya estamos en otro tab apilado sobre TrainingScreen, reemplazarlo evita acumular pila y saltos.
        if (activeRoute == l10n.training_title) {
          Navigator.push(context, route);
        } else {
          Navigator.pushReplacement(context, route);
        }
        return;
      }

      Navigator.pushReplacement(
        context,
        buildInstantRoute<void>(pageBuilder()),
      );
    }

    final bool isAiActive =
        activeTab == AppNavTab.ai || activeRoute == l10n.ai_title;
    final bool isCalendarActive =
        activeTab == AppNavTab.calendar || activeRoute == l10n.calendar;
    final bool isDiaryActive =
        activeTab == AppNavTab.diary || activeRoute == l10n.diary;
    final bool isTipsActive =
        activeTab == AppNavTab.tips || activeRoute == l10n.tipsAndExtras;
    final bool isSettingsActive =
        activeTab == AppNavTab.settings || activeRoute == l10n.settings_title;

    final theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return Material(
      color: isDark ? theme.scaffoldBackgroundColor : theme.colorScheme.surface,
      shape: isDark
          ? null
          : Border(top: BorderSide(color: theme.dividerColor, width: 1)),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildNavItem(
                context: context,
                icon: Icons.auto_awesome,
                label: l10n.ai_title,
                isActive: isAiActive,
                onPressed: () {
                  if (isAiActive) return;
                  navigateTab(AppNavTab.ai, () => const AiScreen());
                },
              ),
              _buildNavItem(
                context: context,
                icon: Icons.calendar_month,
                label: l10n.calendar,
                isActive: isCalendarActive,
                onPressed: () {
                  if (isCalendarActive) return;
                  navigateTab(AppNavTab.calendar, () => const CalendarScreen());
                },
              ),
              if (isTrainingInProgress)
                _buildNavItem(
                  context: context,
                  icon: Icons.fitness_center,
                  label: l10n.training_title,
                  isActive: activeRoute == l10n.training_title,
                  onPressed: () {
                    if (activeRoute == l10n.training_title) return;
                    Navigator.of(context).popUntil(
                      (route) =>
                          route.settings.name == 'TrainingScreen' ||
                          route.isFirst,
                    );
                  },
                )
              else
                _buildNavItem(
                  context: context,
                  icon: Icons.home_rounded,
                  label: l10n.diary,
                  isActive: isDiaryActive,
                  onPressed: () {
                    if (isDiaryActive) return;
                    if (onTabSelected != null) {
                      onTabSelected!(AppNavTab.diary);
                    } else if (myAppState != null) {
                      Navigator.pushReplacement(
                        context,
                        buildInstantRoute<void>(
                          HomeScreen(onLocaleChange: myAppState.setLocale),
                        ),
                      );
                    }
                  },
                ),
              _buildNavItem(
                context: context,
                icon: Icons.lightbulb,
                label: l10n.tipsAndExtras,
                isActive: isTipsActive,
                onPressed: () {
                  if (isTipsActive) return;
                  navigateTab(AppNavTab.tips, () => const TipsExtrasScreen());
                },
              ),
              _buildNavItem(
                context: context,
                icon: Icons.settings,
                label: l10n.settings_title,
                isActive: isSettingsActive,
                onPressed: () {
                  if (isSettingsActive || myAppState == null) return;
                  navigateTab(
                    AppNavTab.settings,
                    () => Settings(onLocaleChange: myAppState.setLocale),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
