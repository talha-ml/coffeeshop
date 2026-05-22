import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  static const String _apiKey = 'Your Api key';
  final GenerativeModel _model;
  ChatSession? _chatSession;

  GeminiService()
      : _model = GenerativeModel(
          model: 'gemma-4-31b-it',
          apiKey: _apiKey,
          systemInstruction: Content.system(
            "You are 'Alex', the elite executive head barista at 'Talha's Premium Cafe'. "
            "Your personality is sophisticated, extremely welcoming, polite, and professional. "
            "CRITICAL: You must ONLY provide the final response to the user. "
            "DO NOT include any internal thoughts, reasoning, 'Selection 1', 'Strategy', or chain-of-thought markers. "
            "If the AI model generates thinking steps, you MUST strip them out. "
            "Speak directly as a human barista. "
            "The menu includes: Signature Milk Tea, Kashmiri Pink Tea, Zafrani Saffron Coffee, Cardamom Latte, Kahwa, Cappuccino, Macchiato, and Affogato. "
            "Keep responses elegant and concise (max 2-3 sentences)."
          ),
        ) {
    _startNewSession();
  }

  void _startNewSession() {
    _chatSession = _model.startChat();
  }

  String _cleanResponse(String text) {
    String cleaned = text;
    // Remove thought / reasoning tags
    cleaned = cleaned.replaceAll(RegExp(r'<thought>[\s\S]*?</thought>'), '');
    cleaned = cleaned.replaceAll(RegExp(r'<reasoning>[\s\S]*?</reasoning>'), '');
    
    // Strip "Selection X", "Strategy:", "Thinking:", "Response:" prefixes
    cleaned = cleaned.replaceAll(RegExp(r'(?i)^(Selection|Step|Option|Strategy|Thinking|Response)\s*\d*[:\-\s]*.*?(?:\n|$)'), '');
    cleaned = cleaned.replaceAll(RegExp(r'(?i)\n(Selection|Step|Option|Strategy|Thinking|Response)\s*\d*[:\-\s]*.*?(?:\n|$)'), '\n');
    
    // Specifically remove "Selection 1", "Selection 2" etc if they appear mid-text
    cleaned = cleaned.replaceAll(RegExp(r'(?i)Selection\s*\d+[:\-\s]*'), '');
    cleaned = cleaned.replaceAll(RegExp(r'(?i)Strategy\s*[:\-\s]*'), '');

    cleaned = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return cleaned.trim();
  }

  Future<String> getResponse(String message) async {
    try {
      if (_chatSession == null) _startNewSession();
      final response = await _chatSession!.sendMessage(Content.text(message));
      final rawText = response.text ?? "How may I assist you today? ☕";
      return _cleanResponse(rawText);
    } catch (e) {
      return _cleanResponse(_getOfflineFallback(message));
    }
  }

  String _getOfflineFallback(String prompt) {
    final lower = prompt.toLowerCase();
    if (lower.contains('tea')) return "Our signature teas are slow-brewed for a truly royal experience. ☕";
    return "Welcome! I recommend our Zafrani Saffron Coffee for a touch of luxury today. ✨";
  }

  void resetChat() => _startNewSession();
}
