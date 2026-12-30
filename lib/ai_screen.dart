// En ai_screen.dart (versión simplificada para mostrar la lógica)

import '../database/database_helper.dart';
import 'widgets/thinking_indicator_ai.dart';
import 'widgets/app_bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';


// --- Modelo para los mensajes del chat ---
class ChatMessage {
  final String text;
  final bool isUser;
  ChatMessage({required this.text, required this.isUser});
}

class AiScreen extends StatefulWidget {
  final bool showBottomNavBar;

  const AiScreen({super.key, this.showBottomNavBar = true});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {

  final genAI = GenerativeModel(model: 'gemini-1.5-flash', apiKey: dotenv.env['GEMINI_API_KEY']!);
  final TextEditingController _controller = TextEditingController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;

  final _languageIdentifier = LanguageIdentifier(confidenceThreshold: 0.5);


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadChatHistory();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _languageIdentifier.close();
    super.dispose();
  }

//función para cargar el historial
  Future<void> _loadChatHistory() async {
    final db = DatabaseHelper.instance;
    final history = await db.getChatHistory();
    final l10n = AppLocalizations.of(context)!;


    if (mounted) {
      setState(() {
        _messages.addAll(history);
        if (_messages.isEmpty) {
          final welcomeMessage = ChatMessage(
            text: l10n.ai_message,
            isUser: false,
          );
          _messages.add(welcomeMessage);
          db.saveChatMessage(welcomeMessage);
        }
      });
    }
  }

  String _buildCoachPrompt({
    required Map<String, dynamic> prefs,
    required String userMessage,
    required bool isSpanish,
  }) {
    final String roleIntro = isSpanish
        ? 'Eres "GymGenie", un entrenador personal experto en fitness y nutrición.\n'
            'Tu objetivo es crear planes personalizados. Tus respuestas deben ser claras, motivadoras y en formato Markdown.\n'
            '**REGLA MUY IMPORTANTE:** Debes responder SIEMPRE en español.'
        : "You are 'GymGenie', an expert fitness and nutrition coach.\n"
            'Your goal is to create personalized plans. Your answers must be clear, motivating, and in Markdown format.\n'
            '**VERY IMPORTANT RULE:** You MUST ALWAYS respond in English.';

    final String userInfoHeader = isSpanish
        ? 'Aquí tienes la información sobre el usuario para personalizar el plan:'
        : "Here is the user's information to personalize the plan:";

    final String goalLabel = isSpanish ? 'Objetivo Principal:' : 'Main Goal:';
    final String equipmentLabel = isSpanish ? 'Equipo Disponible:' : 'Available Equipment:';
    final String likedLabel = isSpanish
        ? 'Ejercicios Preferidos (Intenta incluirlos si es posible):'
        : 'Preferred Exercises (Try to include if possible):';
    final String dislikedLabel = isSpanish
        ? 'Ejercicios No Deseados (NUNCA los incluyas):'
        : 'Disliked Exercises (NEVER include them):';
    final String questionLabel = isSpanish ? 'Pregunta del usuario:' : "User's question:";

    return '''
$roleIntro

$userInfoHeader
- **$goalLabel** ${prefs['goal']}
- **$equipmentLabel** ${prefs['equipment']}
- **$likedLabel**
${prefs['likedExercises']}
- **$dislikedLabel**
${prefs['dislikedExercises']}

---
$questionLabel
$userMessage
''';
  }

  // --- Función para hacer scroll automático hacia el último mensaje ---

  Future<void> _sendMessage() async {
    if (_controller.text.isEmpty || _isLoading) return;

    final userMessageText = _controller.text;
    final userMessage = ChatMessage(text: userMessageText, isUser: true);
    final db = DatabaseHelper.instance;
    final l10n = AppLocalizations.of(context)!;

    setState(() {
      _messages.add(userMessage);
      _isLoading = true;
    });
    _controller.clear();

    await db.saveChatMessage(userMessage);

    // --- LÓGICA DE DETECCIÓN DE IDIOMA ---
    final detectedLanguage = await _languageIdentifier.identifyLanguage(userMessageText);
    final languageForAI = (detectedLanguage == 'und' || detectedLanguage.isEmpty)
        ? l10n.localeName
        : detectedLanguage;

    // --- 1. Lógica para interpretar la intención del usuario y actualizar la DB ---
    String confirmationMessage = "";
    final userMessageLower = userMessageText.toLowerCase();

    // El usuario quiere AÑADIR un ejercicio NO deseado
    if (userMessageLower.contains("no me gusta") || userMessageLower.contains("odio")) {
      final exercise = userMessageLower.split(RegExp(r'no me gusta|odio')).last.trim();
      if (exercise.isNotEmpty) {
        await db.addPreferenceToList('disliked_exercise', exercise);
        await db.removePreferenceFromList('liked_exercise', exercise); // Lo quita de los gustados por si acaso
        confirmationMessage = "Entendido, añadiré '$exercise' a los ejercicios que no te gustan.";
      }
    }
    // El usuario quiere QUITAR un ejercicio de los NO deseados
    else if (userMessageLower.contains("ahora quiero usar") || userMessageLower.contains("ya me gusta")) {
      final exercise = userMessageLower.split(RegExp(r'ahora quiero usar|ya me gusta')).last.trim();
      if (exercise.isNotEmpty) {
        await db.removePreferenceFromList('disliked_exercise', exercise);
        confirmationMessage = "¡Genial! Quitaré '$exercise' de tu lista de no deseados.";
      }
    }
    // El usuario quiere AÑADIR un ejercicio deseado
    else if (userMessageLower.contains("me gusta") || userMessageLower.contains("me encanta")) {
      final exercise = userMessageLower.split(RegExp(r'me gusta|me encanta')).last.trim();
      if (exercise.isNotEmpty) {
        await db.addPreferenceToList('liked_exercise', exercise);
        await db.removePreferenceFromList('disliked_exercise', exercise); // Lo quita de los no gustados
        confirmationMessage = "Perfecto, recordaré que te gusta hacer '$exercise'.";
      }
    }
    // El usuario define su OBJETIVO
    else if (userMessageLower.contains("mi objetivo es")) {
      final goal = userMessageLower.split("mi objetivo es").last.trim();
      if (goal.isNotEmpty) {
        await db.setPreference('user_goal', goal);
        confirmationMessage = "Tu objetivo ha sido actualizado a: '$goal'.";
      }
    }
    // El usuario define su EQUIPO
    else if (userMessageLower.contains("solo tengo") || userMessageLower.contains("puedo usar")) {
      final equipment = userMessageLower.split(RegExp(r'solo tengo|puedo usar')).last.trim();
      if (equipment.isNotEmpty) {
        await db.setPreference('equipment_available', equipment);
        confirmationMessage = "Hecho. Adaptaré las rutinas para usar: '$equipment'.";
      }
    }

    // Si hubo un mensaje de confirmación, lo mostramos y no llamamos a la IA todavía.
    if (confirmationMessage.isNotEmpty) {
      final botMessage = ChatMessage(text: confirmationMessage, isUser: false);
      setState(() {
        _messages.add(botMessage);
        _isLoading = false;
      });
      await db.saveChatMessage(botMessage);
      return;
    }

    // --- 2. Cargar TODAS las preferencias para construir el prompt ---
    final likedExercisesList = await db.getPreferenceList('liked_exercise');
    final dislikedExercisesList = await db.getPreferenceList('disliked_exercise');

    final prefs = {
      'goal': await db.getPreference('user_goal') ?? l10n.ai_unspecified,
      'equipment': await db.getPreference('equipment_available') ?? l10n.ai_unspecified,
      'likedExercises': likedExercisesList.isNotEmpty
          ? '- ${likedExercisesList.join('\n- ')}'
          : l10n.ai_none,
      'dislikedExercises': dislikedExercisesList.isNotEmpty
          ? '- ${dislikedExercisesList.join('\n- ')}'
          : l10n.ai_none,
    };

    final String finalPrompt = _buildCoachPrompt(
      prefs: prefs,
      userMessage: userMessageText,
      isSpanish: languageForAI == 'es',
    );


    // --- 4. Llamar a la API y mostrar la respuesta ---

        try {
    final response = await genAI.generateContent([Content.text(finalPrompt)]);
    final aiResponse = response.text ?? l10n.ai_fallback_response;
    final botMessage = ChatMessage(text: aiResponse, isUser: false);
    setState(() {
    _messages.add(botMessage);
    });
    await db.saveChatMessage(botMessage);
    } catch (e) {
      print("----------- ERROR DE LA API GEMINI -----------");
      print(e);
      print("------------------------------------------");
      final errorMessage = ChatMessage(text: l10n.ai_error_connection, isUser: false);
      setState(() {
        _messages.add(errorMessage);
      });
      await db.saveChatMessage(errorMessage);
    } finally {
    setState(() {
    _isLoading = false;
    });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        title: Text(l10n.ai_title),
      ),
      bottomNavigationBar: widget.showBottomNavBar
          ? AppBottomNavBar(activeRoute: l10n.ai_title)
          : null,
      body: Column(
        children: [
          // --- Lista de mensajes del chat ---
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: _messages.length,
              reverse: true,
              itemBuilder: (context, index) {
                final message = _messages.reversed.toList()[index];
                return ChatMessageBubble(message: message);
              },
            ),
          ),
          // --- Indicador de carga ---
          if (_isLoading)
            const Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
                  child: ThinkingIndicatorai(),
                ),
              ],
            ),
          // --- Campo de texto para enviar mensajes ---
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(hintText: l10n.ai_placeholder),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.send, color: Theme.of(context).primaryColor),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
class ChatMessageBubble extends StatelessWidget {
  final ChatMessage message;
  const ChatMessageBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;

    // Estilos personalizados para el Markdown
    final markdownStyle = MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: theme.textTheme.bodyMedium?.copyWith(
        color: isUser ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
      ),
      listBullet: theme.textTheme.bodyMedium?.copyWith(
        color: isUser ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
      ),
      h1: theme.textTheme.headlineLarge?.copyWith(
        color: isUser ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
      ),
      h2: theme.textTheme.headlineMedium?.copyWith(
        color: isUser ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
      ),
    );

    return Row(
      mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          decoration: BoxDecoration(
            color: isUser ? theme.primaryColor : theme.colorScheme.surface,
            border: !isUser && theme.brightness == Brightness.light
                ? Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.6))
                : null,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: isUser ? const Radius.circular(20) : const Radius.circular(0),
              bottomRight: isUser ? const Radius.circular(0) : const Radius.circular(20),
            ),
          ),
          child: MarkdownBody(
            data: message.text,
            styleSheet: markdownStyle,
            selectable: true,
          ),
        ),
      ],
    );
  }
}
