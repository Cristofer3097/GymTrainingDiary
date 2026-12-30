import 'ai_screen.dart';
import 'calendar.dart';
import 'extras.dart';
import 'settings.dart';
import 'package:flutter/material.dart';
import 'training_screen.dart'; //
import '../database/database_helper.dart'; //
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../utils/localization_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'widgets/app_bottom_nav_bar.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:reorderable_grid_view/reorderable_grid_view.dart';
import 'controllers/theme_controller.dart';
import 'theme/app_themes.dart';

//colores principales
const Color amarilloPrincipal = AppThemes.amarilloPrincipal;
const Color fondoOscuro = AppThemes.fondoOscuro;
const Color colorAppBar = AppThemes.colorAppBarOscuro;
const Color negroBoton = AppThemes.negroBoton;
const Color grisContenedor = AppThemes.grisContenedor;
const Color grisTextField = AppThemes.grisTextField;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Asegurar que los bindings estén inicializados
  await dotenv.load(fileName: ".env");
  await initializeDateFormatting('es_ES', null); // Inicializar datos para español
  await ThemeController.instance.initialize();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  final Future<List<Map<String, dynamic>>> Function()? loadTemplates;
  final ThemeController? themeController;

  const MyApp({
    super.key,
    this.loadTemplates,
    this.themeController,
  });

  @override
  State<MyApp> createState() => MyAppState();
}

class MyAppState extends State<MyApp> {
  Locale _locale = const Locale('en');
  static const String _kLanguagePreferenceKey = 'user_preferred_language';
  late final ThemeController _themeController;

  @override
  void initState() {
    super.initState();
    _themeController = widget.themeController ?? ThemeController.instance;
    _themeController.initialize();
    _loadLocale();
  }

// Método para cargar el idioma guardado
  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final String? languageCode = prefs.getString(_kLanguagePreferenceKey);

    if (languageCode != null && languageCode.isNotEmpty) {
      // 1. Prioridad: El usuario ya guardó una preferencia. La usamos.
      if (mounted) {
        setState(() {
          _locale = Locale(languageCode);
        });
      }
    } else {

      final deviceLocale = WidgetsBinding.instance.platformDispatcher.locale;

      for (var supportedLocale in AppLocalizations.supportedLocales) {
        if (supportedLocale.languageCode == deviceLocale.languageCode) {

          if (mounted) {
            setState(() {
              _locale = deviceLocale;
            });
          }

          return; // Salimos de la función, ya encontramos el idioma correcto.
        }
      }

    }
  }

  // Método para guardar el idioma seleccionado
  Future<void> _saveLocale(String languageCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLanguagePreferenceKey, languageCode);
  }

  // Cambia el idioma de la app y guarda la preferencia.
  void setLocale(Locale locale) {
    if (!mounted) return;
    setState(() {
      _locale = locale;
    });
    _saveLocale(locale.languageCode); // Guardar la nueva preferencia
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _themeController,
      builder: (context, _) {
        return MaterialApp(
          onGenerateTitle: (BuildContext context) {
            return AppLocalizations.of(context)?.appTitle ?? 'Gym Diary';
          },
          theme: AppThemes.lightTheme,
          darkTheme: AppThemes.darkTheme,
          themeMode: _themeController.themeMode,
          localizationsDelegates: AppLocalizations.localizationsDelegates, // Usar el generado
          supportedLocales: AppLocalizations.supportedLocales,       // Usar el generado
          locale: _locale, // El locale actual del estado
          home: MainNavigationShell(
            onLocaleChange: setLocale,
            loadTemplates: widget.loadTemplates,
            themeController: _themeController,
          ),
        );
      },
    );
  }
}

/// Contenedor raíz que mantiene fija la barra inferior entre pestañas sin parpadeos.
class MainNavigationShell extends StatefulWidget {
  final void Function(Locale) onLocaleChange;
  final Future<List<Map<String, dynamic>>> Function()? loadTemplates;
  final ThemeController? themeController;

  const MainNavigationShell({
    super.key,
    required this.onLocaleChange,
    this.loadTemplates,
    this.themeController,
  });

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  AppNavTab _currentTab = AppNavTab.diary;
  int _homeRefreshVersion = 0;

  void _selectTab(AppNavTab tab) {
    if (_currentTab == tab) return;
    setState(() {
      _currentTab = tab;
    });
  }

  Widget _buildActiveScreen() {
    switch (_currentTab) {
      case AppNavTab.ai:
        return const AiScreen(showBottomNavBar: false);
      case AppNavTab.calendar:
        return const CalendarScreen(showBottomNavBar: false);
      case AppNavTab.diary:
        return HomeScreen(
          key: ValueKey('home_$_homeRefreshVersion'),
          onLocaleChange: widget.onLocaleChange,
          loadTemplates: widget.loadTemplates,
          showBottomNavBar: false,
        );
      case AppNavTab.tips:
        return const TipsExtrasScreen(showBottomNavBar: false);
      case AppNavTab.settings:
        return Settings(
          onLocaleChange: widget.onLocaleChange,
          themeController: widget.themeController,
          showBottomNavBar: false,
          onImportCompleted: () {
            setState(() {
              _homeRefreshVersion++;
              _currentTab = AppNavTab.diary;
            });
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentTab == AppNavTab.diary,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentTab != AppNavTab.diary) {
          setState(() {
            _currentTab = AppNavTab.diary;
          });
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: _buildActiveScreen(),
        bottomNavigationBar: AppBottomNavBar(
          activeTab: _currentTab,
          onTabSelected: _selectTab,
        ),
      ),
    );
  }
}

// ---- WIDGET PRINCIPAL DE NAVEGACIÓN ----
class HomeScreen extends StatefulWidget {
  final void Function(Locale) onLocaleChange;
  final Future<List<Map<String, dynamic>>> Function()? loadTemplates;
  final bool showBottomNavBar;

  const HomeScreen({
    Key? key,
    required this.onLocaleChange,
    this.loadTemplates,
    this.showBottomNavBar = true,
  }) : super(key: key);
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> templates = [];

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  void _loadTemplates() async {
    final List<Map<String, dynamic>> tpls;
    if (widget.loadTemplates != null) {
      tpls = await widget.loadTemplates!();
    } else {
      await DatabaseHelper.instance.database;
      tpls = await DatabaseHelper.instance.getAllTemplates();
    }
    if (mounted) {
      setState(() {
        templates = List.from(tpls);
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(l10n.appTitle),
        centerTitle: true,
      ),
      bottomNavigationBar: widget.showBottomNavBar
          ? AppBottomNavBar(activeRoute: l10n.diary)
          : null,

      body: Padding(
        padding: const EdgeInsets.all(16.0), //
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, // Para que los botones ocupen el ancho
          children: [
            // Considera si la imagen del logo es necesaria o cómo se ve en tema oscuro
            // Image.asset('assets/logo.png', height: 80, color: amarilloPrincipal), //
            // const SizedBox(height: 24),

            ElevatedButton(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  AppBottomNavBar.buildInstantRoute<dynamic>(
                    const TrainingScreen(),
                    name: 'TrainingScreen',
                  ),
                );
                if (result == true) {
                  _loadTemplates(); //
                }
              },

              child: Text(l10n.startTraining),
            ),
            const SizedBox(height: 24),
      Expanded( // Para que esta sección tome el espacio disponible
        child: Container(
          padding: const EdgeInsets.all(12.0), // Padding interno para el contenido
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(10.0), // Bordes redondeados como las cards
            border: Theme.of(context).brightness == Brightness.light
                ? Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5))
                : null,
          ),
    child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
            Text(
              l10n.templates,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.9),
              ), //
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
          Expanded(
            child: templates.isEmpty
                ? Center(
                child: Text(
                  l10n.noTemplatesSaved,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 15),
                ))
                : ReorderableGridView.builder(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 100),
                physics: const AlwaysScrollableScrollPhysics(),
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    final element = templates.removeAt(oldIndex);
                    if (newIndex > templates.length) {
                      newIndex = templates.length;
                    }

                    templates.insert(newIndex, element);
                  });

                  DatabaseHelper.instance.updateTemplatesOrder(templates);
                },
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 2.2,
                ),
                itemCount: templates.length,
                itemBuilder: (context, index) {
                  final template = templates[index];
                  final String displayTemplateName = getLocalizedTemplateName(context, template);
                  final templateId = template['id'];

                  final Key itemKey = ValueKey(templateId);
                  if (templateId == null) return Container(key: itemKey);
                  return ReorderableDragStartListener(
                    key: itemKey, // identificar el item
                    index: index, // saber qué posición se mueve
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        elevation: 3,
                        shadowColor: Colors.black45,
                      ),
                      onPressed: () async {
                        final db = DatabaseHelper.instance;
                        final exercises = await db.getTemplateExercises(templateId);

                        await showDialog(
                          context: context,
                          builder: (BuildContext dialogContext) {
                            return TemplatePreviewDialog(
                              templateId: templateId,
                              templateName: displayTemplateName,
                              exercises: exercises,
                            );
                          },
                        );
                        if (mounted) {
                          _loadTemplates();
                        }
                      },
                      child: Text(displayTemplateName,
                          textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                  );
                }),
          ),
    ],
    ),
        ),
      ),
          ],
        ),
      ),
    );
  }
}

class TemplatePreviewDialog extends StatefulWidget {
  final int templateId; //
  final String templateName; //
  final List<Map<String, dynamic>> exercises; //

  const TemplatePreviewDialog({
    Key? key, //
    required this.templateId, //
    required this.templateName, //
    required this.exercises, //
  }) : super(key: key);

  @override
  State<TemplatePreviewDialog> createState() => _TemplatePreviewDialogState();
}
class _TemplatePreviewDialogState extends State<TemplatePreviewDialog> {
  late String currentName;

  @override
  void initState() {
    super.initState();
    currentName = widget.templateName;
  }

  void _renameTemplate() {
    final l10n = AppLocalizations.of(context)!;
    TextEditingController controller = TextEditingController(text: currentName);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.training_edit_title), // O usa "Renombrar Plantilla"
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.training_template_name,
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                final newName = controller.text.trim();
                await DatabaseHelper.instance.updateTemplateName(widget.templateId, newName);
                setState(() {
                  currentName = newName;
                });
                Navigator.pop(ctx);
              }
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog( // Se aplica DialogTheme
      titlePadding: const EdgeInsets.fromLTRB(24, 16, 12, 0),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              currentName,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18),
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit, color: Theme.of(context).primaryColor, size: 20),
            tooltip: "Renombrar",
            onPressed: _renameTemplate,
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: widget.exercises.isEmpty
            ? Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 20.0), //
              child: Text(l10n.template_exercise), //
            ))
            : ListView.builder(
          shrinkWrap: true,
          itemCount: widget.exercises.length,
          itemBuilder: (context, index) {
            final exercise = widget.exercises[index];
            final exerciseName = getLocalizedExerciseName(context, exercise);
            return ListTile(
              title: Text('${index + 1}. $exerciseName'),
              contentPadding: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
            );
          },
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween, //
      actionsPadding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0), //
      actions: <Widget>[
        ElevatedButton( // Usa TextButtonTheme
          child: Text(l10n.returnbutton), //
          onPressed: () { //
            Navigator.of(context).pop(); //
          },
        ),
        ElevatedButton( // Botón de Borrar
          style: Theme.of(context).elevatedButtonTheme.style?.copyWith( // Hereda del tema pero cambia colores
            backgroundColor: WidgetStateProperty.all(Colors.red.shade700),
            foregroundColor: WidgetStateProperty.all(Colors.white),
            side: WidgetStateProperty.all(BorderSide(color: Theme.of(context).primaryColor, width: 1.5)),
          ),
          child: Text(l10n.deleteButton), //
          onPressed: () async { //
            final bool? confirmedDelete = await showDialog<bool>(
              context: context,
              builder: (BuildContext confirmDialogContext) {
                return ConfirmDeleteDialog(
                  templateId: widget.templateId,
                  templateName: currentName,
                );
              },
            );
            if (confirmedDelete == true) {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop(true);
              }
            }
          },
        ),
        ElevatedButton( // Botón Iniciar, usa ElevatedButtonTheme global
          child: Text(l10n.go), //
          onPressed: () async { //
            final dynamic trainingScreenResult = await Navigator.push(
              context,
              AppBottomNavBar.buildInstantRoute<dynamic>(
                TrainingScreen(
                  initialExercises: widget.exercises,
                  templateName: currentName,
                ),
                name: 'TrainingScreen',
              ),
            );
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop(trainingScreenResult);
            }
          },
        ),
      ],
    );
  }
}

class ConfirmDeleteDialog extends StatelessWidget {
  final int templateId; //
  final String templateName; //

  const ConfirmDeleteDialog({
    Key? key, //
    required this.templateId, //
    required this.templateName, //
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog( // Aplicará DialogTheme
      title:  Text(l10n.template_question), //
      content: Text(l10n.template_question2(templateName)), //
      actionsAlignment: MainAxisAlignment.spaceAround, //
      actions: <Widget>[
        TextButton( // Aplicará TextButtonTheme
          child: Text(l10n.cancel), //
          onPressed: () { //
            Navigator.of(context).pop(false); //
          },
        ),
        ElevatedButton( // Botón de confirmación de borrado
          style: Theme.of(context).elevatedButtonTheme.style?.copyWith( // Hereda del tema pero cambia colores
            backgroundColor: WidgetStateProperty.all(Theme.of(context).colorScheme.error), // Usa el color de error del tema
            foregroundColor: WidgetStateProperty.all(Theme.of(context).colorScheme.onError),
            side: WidgetStateProperty.all(BorderSide(color: Theme.of(context).primaryColor, width: 1.5)),
          ),
          child: Text(l10n.deleteButton), //
          onPressed: () async { //
            final db = DatabaseHelper.instance; //
            await db.deleteTemplate(templateId); //
            Navigator.of(context).pop(true); //
          },
        ),
      ],
    );
  }
}
