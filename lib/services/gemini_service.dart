import 'package:google_generative_ai/google_generative_ai.dart';

// ─────────────────────────────────────────────────────────────────
// GeminiService
// Uses gemini-pro (v1beta compatible) with a crafted system prompt
// baked into each request for reliable chatbot behavior.
// ─────────────────────────────────────────────────────────────────
class GeminiService {
  static const _apiKey = "AIzaSyCB7p4MENDrHNUI5TUt-aJLDZjIlAjggWQ";

  // gemini-flash-latest is the active working model for this API key on v1beta
  static final _model = GenerativeModel(
    model: 'gemini-flash-latest',
    apiKey: _apiKey,
  );

  // ── System persona (prepended to every chatbot message) ──
  static const _systemPrompt =
      'You are ShelfLife AI, an expert food & cooking assistant built into '
      'the ShelfLife grocery app. '
      'Help the user with: detailed recipes with step-by-step instructions, '
      'food storage tips, expiry & freshness advice, healthy eating, '
      'ingredient substitutions, and creative meal ideas from fridge items. '
      'Always format recipes clearly: list Ingredients first, then numbered Steps. '
      'Be warm, helpful and beginner-friendly. '
      'Use bullet points and numbered lists where appropriate. '
      'If asked about something unrelated to food or cooking, politely '
      'redirect to food topics.\n\n';

  // ── Chat history for multi-turn conversation ──
  // Each entry is {'role': 'user'|'model', 'text': '...'}
  static final List<Map<String, String>> _history = [];

  /// Clear conversation history (called on "Clear chat" button).
  static void resetChat() {
    _history.clear();
  }

  // ────────────────────────────────────────────────────────────
  // EXISTING: single-shot recipe generation (unchanged)
  // ────────────────────────────────────────────────────────────
  static Future<String> getRecipes(List<String> items) async {
    final prompt =
        'Suggest a simple recipe using these ingredients: ${items.join(", ")}. '
        'List ingredients first, then give clear numbered steps.';

    final response = await _model.generateContent([
      Content.text(prompt),
    ]);

    return response.text ?? 'No response from AI';
  }

  // ────────────────────────────────────────────────────────────
  // CHATBOT: multi-turn conversation using Content history
  // ────────────────────────────────────────────────────────────
  static Future<String> chat(String userMessage) async {
    // Build full contents list: system prompt as first user turn,
    // then alternating history, then current message.
    final contents = <Content>[];

    if (_history.isEmpty) {
      // First message: include system persona as context
      contents.add(Content.text('$_systemPrompt$userMessage'));
    } else {
      // Re-build history as alternating user/model turns
      for (final entry in _history) {
        if (entry['role'] == 'user') {
          contents.add(Content.text(entry['text']!));
        } else {
          contents.add(Content(
            'model',
            [TextPart(entry['text']!)],
          ));
        }
      }
      // Add current user message
      contents.add(Content.text(userMessage));
    }

    final response = await _model.generateContent(contents);
    final reply = response.text?.trim();

    if (reply == null || reply.isEmpty) {
      return 'Sorry, I didn\'t get a response. Please try again.';
    }

    // Store in history for next turn
    if (_history.isEmpty) {
      // Store with system prompt prepended (what was actually sent)
      _history.add({'role': 'user', 'text': '$_systemPrompt$userMessage'});
    } else {
      _history.add({'role': 'user', 'text': userMessage});
    }
    _history.add({'role': 'model', 'text': reply});

    // Keep history bounded to last 20 turns to avoid token overflow
    if (_history.length > 40) {
      _history.removeRange(0, 2);
    }

    return reply;
  }
}