import 'package:flutter/material.dart';

class RecipeDetailScreen extends StatelessWidget {
  final String title;
  final String content;
  final String dateText;

  const RecipeDetailScreen({
    super.key,
    required this.title,
    required this.content,
    required this.dateText,
  });

  Widget _renderAIText(String text, BuildContext context) {
    // Basic rendering for the markdown-like content to make it readable.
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
        final headingText = line.replaceFirst(RegExp(r'^#+\s*'), '');
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(
            headingText,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Colors.orange,
            ),
          ),
        ));
        continue;
      }

      // Bullet points: *, -, •
      if (RegExp(r'^[\*\-•]\s').hasMatch(line)) {
        final bulletText = line.replaceFirst(RegExp(r'^[\*\-•]\s*'), '');
        widgets.add(Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 6, right: 8),
                child: Icon(Icons.circle, size: 6, color: Colors.orange),
              ),
              Expanded(
                child: Text(
                  bulletText.replaceAll('**', ''),
                  style: const TextStyle(fontSize: 15, height: 1.4),
                ),
              ),
            ],
          ),
        ));
        continue;
      }

      // Normal text
      widgets.add(Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          line.replaceAll('**', ''),
          style: const TextStyle(fontSize: 15, height: 1.4),
        ),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Recipe Details"),
        backgroundColor: Colors.orange,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (dateText.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    "Saved on $dateText",
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            const Divider(color: Colors.orange, thickness: 1),
            const SizedBox(height: 16),
            _renderAIText(content, context),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
