import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/gemini_service.dart';

// ─────────────────────────────────────────────
// DATA MODEL
// ─────────────────────────────────────────────
class ChatMessage {
  final String text;
  final bool isUser;
  final bool isError;

  const ChatMessage({
    required this.text,
    required this.isUser,
    this.isError = false,
  });
}

// ─────────────────────────────────────────────
// CHATBOT SCREEN
// ─────────────────────────────────────────────
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;

  // ── Brand colours ──────────────────────────
  static const Color _orange = Color(0xFFFF6B35);
  static const Color _orangeLight = Color(0xFFFFF3EE);
  static const Color _orangeDark = Color(0xFFE85D25);
  static const Color _bg = Color(0xFFF5F5F5);
  static const Color _white = Colors.white;
  static const Color _textDark = Color(0xFF1C1C1E);
  static const Color _textGrey = Color(0xFF8E8E93);

  // ── Quick suggestion chips ──────────────────
  static const List<Map<String, String>> _suggestions = [
    {'emoji': '🍳', 'text': 'Quick breakfast ideas'},
    {'emoji': '🥗', 'text': 'How to store leafy greens?'},
    {'emoji': '🍗', 'text': 'Easy chicken recipe'},
    {'emoji': '🥛', 'text': 'How long does milk last?'},
    {'emoji': '🍕', 'text': 'Leftover meal ideas'},
    {'emoji': '🧅', 'text': 'Ingredient substitutions'},
  ];

  // ── Welcome message ────────────────────────
  static const String _welcomeText =
      'Hi! I\'m your ShelfLife AI Assistant 🍽️\n\n'
      'I can help you with:\n'
      '• Detailed recipes & cooking tips\n'
      '• Food storage & freshness advice\n'
      '• Healthy meal planning\n'
      '• Ingredient substitutions\n'
      '• Meal ideas from your fridge\n\n'
      'Try a suggestion below or ask me anything!';

  @override
  void initState() {
    super.initState();
    _messages.add(const ChatMessage(text: _welcomeText, isUser: false));
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ── Save Recipe ────────────────────────────
  void _saveRecipe(String text) {
    final box = Hive.box('recipesBox');
    
    // Extract a basic title (e.g. first line or heading)
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    String title = "AI Recipe";
    
    // Find the first actual heading for the title, fallback to first line
    final headingLine = lines.firstWhere((l) => l.startsWith('#'), orElse: () => "");
    if (headingLine.isNotEmpty) {
      title = headingLine.replaceAll(RegExp(r'^[#*\-]+'), '').trim();
      title = title.replaceAll('**', ''); // remove bold asterisks if any
    } else if (lines.isNotEmpty) {
      title = lines.first.replaceAll(RegExp(r'^[#*\-]+'), '').trim();
      title = title.replaceAll('**', '');
    }

    // Clean up title common prefixes
    if (title.toLowerCase().startsWith('sure') || title.toLowerCase().startsWith('here')) {
      title = "AI Recipe";
    }

    // Check for duplicates
    for (int i = 0; i < box.length; i++) {
      final recipe = box.getAt(i) as Map<dynamic, dynamic>;
      if (recipe['content'] == text) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recipe already saved! ⚠️')),
        );
        return;
      }
    }

    box.add({
      'title': title,
      'content': text,
      'timestamp': DateTime.now().toIso8601String(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Recipe saved to Recipes screen! ✅'), backgroundColor: Colors.green),
    );
  }

  // ── Send message ───────────────────────────
  Future<void> _sendMessage(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _isTyping) return;

    _inputController.clear();
    _focusNode.requestFocus();

    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
      _isTyping = true;
    });
    _scrollToBottom();

    try {
      final reply = await GeminiService.chat(text);
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(ChatMessage(text: reply.trim(), isUser: false));
      });
    } catch (e, stack) {
      // Print full error to debug console for easy diagnosis
      debugPrint('🔴 Gemini Error: $e');
      debugPrint('Stack: $stack');
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(ChatMessage(
          text: '⚠️ Error from AI:\n\n${e.toString()}',
          isUser: false,
          isError: true,
        ));
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _clearChat() {
    GeminiService.resetChat(); // reset session memory
    setState(() {
      _messages.clear();
      _messages.add(const ChatMessage(text: _welcomeText, isUser: false));
    });
  }

  // ── BUILD ──────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _appBar(),
      body: Column(
        children: [
          Expanded(
            child: _messages.length == 1
                ? _welcomeView()
                : _chatList(),
          ),
          if (_isTyping) _typingBubble(),
          _inputBar(),
        ],
      ),
    );
  }

  // ── APP BAR ────────────────────────────────
  PreferredSizeWidget _appBar() {
    return AppBar(
      backgroundColor: _orange,
      elevation: 0,
      automaticallyImplyLeading: false,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: _white, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0x44FFFFFF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: _white, size: 19),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'ShelfLife AI',
                style: TextStyle(
                    color: _white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700),
              ),
              Text(
                'Food & Recipe Expert',
                style: TextStyle(
                    color: _white.withValues(alpha: 0.85),
                    fontSize: 11),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded, color: _white),
          tooltip: 'Clear chat',
          onPressed: _clearChat,
        ),
      ],
    );
  }

  // ── WELCOME VIEW ───────────────────────────
  Widget _welcomeView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBubble(_messages.first),
          const SizedBox(height: 28),
          const Text(
            'QUICK SUGGESTIONS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _textGrey,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          ..._suggestions.map((s) => _suggestionTile(s)),
        ],
      ),
    );
  }

  Widget _suggestionTile(Map<String, String> s) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: _white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _sendMessage('${s['emoji']} ${s['text']}'),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Text(s['emoji']!, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s['text']!,
                    style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: _textDark),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: _textGrey, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── CHAT LIST ──────────────────────────────
  Widget _chatList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: _messages.length,
      itemBuilder: (_, i) => _buildBubble(_messages[i]),
    );
  }

  // ── BUBBLE ─────────────────────────────────
  Widget _buildBubble(ChatMessage msg) {
    final isUser = msg.isUser;
    return Padding(
      padding: EdgeInsets.only(
        bottom: 12,
        left: isUser ? 56 : 0,
        right: isUser ? 0 : 56,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          // AI avatar
          if (!isUser)
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(right: 8, bottom: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_orange, _orangeDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: _white, size: 16),
            ),

          // Message content
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              decoration: BoxDecoration(
                color: isUser
                    ? _orange
                    : (msg.isError
                        ? const Color(0xFFFFF3E0)
                        : _white),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.07),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
                border: msg.isError
                    ? Border.all(
                        color: Colors.orange.shade300, width: 1)
                    : null,
              ),
                  child: isUser
                      ? Text(
                          msg.text,
                          style: const TextStyle(
                              color: _white,
                              fontSize: 14.5,
                              height: 1.45),
                        )
                      : _renderAIText(msg.text, msg.isError),
                ),
                if (!isUser && !msg.isError && msg.text != _welcomeText)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 4),
                    child: OutlinedButton.icon(
                      onPressed: () => _saveRecipe(msg.text),
                      icon: const Icon(Icons.bookmark_add_outlined, size: 16, color: _orange),
                      label: const Text('Save Recipe', style: TextStyle(color: _orange, fontSize: 12, fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: _orange),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                        minimumSize: const Size(0, 32),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // User avatar
          if (isUser)
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(left: 8, bottom: 2),
              decoration: BoxDecoration(
                color: _orangeDark,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.person_rounded,
                  color: _white, size: 18),
            ),
        ],
      ),
    );
  }

  // ── MARKDOWN-STYLE TEXT RENDERER ───────────
  // Handles: **bold**, *italic*, ## headings, • bullets, numbered lists
  Widget _renderAIText(String text, bool isError) {
    final baseColor = isError ? Colors.orange.shade900 : _textDark;
    final lines = text.split('\n');
    final widgets = <Widget>[];

    for (final rawLine in lines) {
      final line = rawLine.trim();

      if (line.isEmpty) {
        widgets.add(const SizedBox(height: 6));
        continue;
      }

      // ## Heading
      if (line.startsWith('## ') || line.startsWith('# ')) {
        final content = line.replaceFirst(RegExp(r'^#+\s*'), '');
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 2),
          child: Text(
            content,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15.5,
              color: _orange,
            ),
          ),
        ));
        continue;
      }

      // Bullet points: *, -, •
      if (RegExp(r'^[\*\-•]\s').hasMatch(line)) {
        final content = line.replaceFirst(RegExp(r'^[\*\-•]\s*'), '');
        widgets.add(Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 8),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _orange,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(
                child: _inlineText(content, baseColor),
              ),
            ],
          ),
        ));
        continue;
      }

      // Numbered list: 1. 2. etc.
      final numberedMatch = RegExp(r'^(\d+)\.\s(.+)').firstMatch(line);
      if (numberedMatch != null) {
        final number = numberedMatch.group(1)!;
        final content = numberedMatch.group(2)!;
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 22,
                height: 22,
                margin: const EdgeInsets.only(right: 8, top: 1),
                decoration: BoxDecoration(
                  color: _orangeLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: Text(
                    number,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _orangeDark),
                  ),
                ),
              ),
              Expanded(child: _inlineText(content, baseColor)),
            ],
          ),
        ));
        continue;
      }

      // Bold line (entire line is **bold**)
      if (line.startsWith('**') && line.endsWith('**') && line.length > 4) {
        final content = line.substring(2, line.length - 2);
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Text(
            content,
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
                color: baseColor),
          ),
        ));
        continue;
      }

      // Normal text (with inline **bold** support)
      widgets.add(Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: _inlineText(line, baseColor),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  // Renders inline **bold** spans
  Widget _inlineText(String text, Color baseColor) {
    final parts = text.split('**');
    if (parts.length == 1) {
      return Text(
        text,
        style: TextStyle(
            fontSize: 14.5, height: 1.5, color: baseColor),
      );
    }
    final spans = <TextSpan>[];
    for (int i = 0; i < parts.length; i++) {
      spans.add(TextSpan(
        text: parts[i],
        style: TextStyle(
          fontWeight: i.isOdd ? FontWeight.w700 : FontWeight.normal,
          fontSize: 14.5,
          height: 1.5,
          color: baseColor,
        ),
      ));
    }
    return RichText(text: TextSpan(children: spans));
  }

  // ── TYPING INDICATOR ───────────────────────
  Widget _typingBubble() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(right: 8, bottom: 2),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_orange, _orangeDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: _white, size: 16),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: _white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(18),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.07),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const _TypingDots(),
          ),
        ],
      ),
    );
  }

  // ── INPUT BAR ──────────────────────────────
  Widget _inputBar() {
    return Container(
      padding: EdgeInsets.only(
        left: 14,
        right: 10,
        top: 10,
        bottom: MediaQuery.of(context).padding.bottom + 10,
      ),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Text input
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 130),
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                    color: _orange.withValues(alpha: 0.35), width: 1.5),
              ),
              child: TextField(
                controller: _inputController,
                focusNode: _focusNode,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.send,
                onSubmitted: _sendMessage,
                style: const TextStyle(
                    fontSize: 14.5, color: _textDark, height: 1.4),
                decoration: InputDecoration(
                  hintText: 'Ask about recipes, storage tips…',
                  hintStyle:
                      const TextStyle(color: _textGrey, fontSize: 14),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 11),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Send button
          GestureDetector(
            onTap: () => _sendMessage(_inputController.text),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _isTyping
                      ? [Colors.grey.shade300, Colors.grey.shade400]
                      : [_orange, _orangeDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: _isTyping
                    ? []
                    : [
                        BoxShadow(
                          color: _orange.withValues(alpha: 0.45),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
              ),
              child: const Icon(Icons.send_rounded,
                  color: _white, size: 21),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ANIMATED TYPING DOTS
// ─────────────────────────────────────────────
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
    _anim = Tween(begin: 0.0, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final phase = (_anim.value - i * 0.25).abs() % 1.0;
          final scale = 0.6 + 0.5 * (1 - (phase * 2 - 1).abs().clamp(0, 1));
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.5),
            child: Transform.scale(
              scale: scale.clamp(0.6, 1.1),
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF6B35),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
