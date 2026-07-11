import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'recipe_detail_screen.dart';

class RecipesScreen extends StatelessWidget {
  const RecipesScreen({super.key});



  void _deleteRecipe(BuildContext context, int index) {
    final box = Hive.box('recipesBox');
    box.deleteAt(index);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Recipe deleted 🗑️')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Saved Recipes"),
        backgroundColor: Colors.orange,
      ),
      body: ValueListenableBuilder(
        valueListenable: Hive.box('recipesBox').listenable(),
        builder: (context, Box box, _) {
          if (box.isEmpty) {
            return const Center(
              child: Text(
                "No recipes saved yet 🍽️",
                style: TextStyle(fontSize: 18),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: box.length,
            itemBuilder: (context, index) {
              final recipe = box.getAt(index) as Map<dynamic, dynamic>;
              final title = recipe['title'] ?? 'Unknown Recipe';
              final content = recipe['content'] ?? '';
              final timestamp = recipe['timestamp'] ?? '';

              // Extract preview text targeting steps/instructions
              final allLines = content.toString().split('\n').map((l) => l.trim()).toList();
              int startIndex = 0;
              for (int i = 0; i < allLines.length; i++) {
                final lower = allLines[i].toLowerCase();
                if (lower.contains('instruction') || lower.contains('step') || lower.contains('direction')) {
                  startIndex = i + 1;
                  break;
                }
              }
              
              final previewLines = allLines.sublist(startIndex)
                  .where((l) => l.isNotEmpty && !l.startsWith('#'))
                  .toList();

              String previewText = previewLines.take(3).join(' ').replaceAll(RegExp(r'[*_\-•]'), '').trim();
              
              if (previewText.isEmpty) {
                // fallback if no steps found
                previewText = allLines.where((l) => l.isNotEmpty && !l.startsWith('#')).take(2).join(' ').replaceAll(RegExp(r'[*_\-•]'), '').trim();
              }

              if (previewText.length > 100) {
                previewText = '${previewText.substring(0, 100)}...';
              }

              String dateText = '';
              if (timestamp.isNotEmpty) {
                try {
                  final date = DateTime.parse(timestamp);
                  dateText = "${date.day}/${date.month}/${date.year}";
                } catch (e) {
                  dateText = '';
                }
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: const BorderSide(color: Colors.orange, width: 1.5),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        previewText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: Colors.black87),
                      ),
                      if (dateText.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          "Saved on: $dateText",
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ]
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _deleteRecipe(context, index),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RecipeDetailScreen(
                          title: title,
                          content: content,
                          dateText: dateText,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
