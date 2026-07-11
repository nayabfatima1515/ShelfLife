import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  static const String apiKey = "key"; // 👈 replace with real key

  // ================================
  // 🧹 1. CLEAN TEXT (OCR FIX)
  // ================================
  static String cleanText(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .replaceAll('  ', ' ')
        .trim();
  }

  // ================================
  // 📦 2. RULE-BASED CATEGORIZATION
  // ================================
  static String getCategoryByRules(String item) {
    final text = item.toLowerCase();

    const dairy = ["milk", "cheese", "butter", "curd", "yogurt", "amul","Cream","Desserts","ice cream"];
    const fruits = ["banana","apple",  "orange", "grape","Papaya","pear","peach","watermelon","lemon","kiwi","cherry","guava","strawberry","Ressberry","blueberry","raspberry"];
    const vegetables = ["Potato", "carrot" ,"Tomatoes", "Onion", "Carrot", "Cucumber", "Spinach", "Cabbage", "Cauliflower", "Peas", "Bell Pepper", "Garlic", "Ginger", "Lettuce"];
    const meat = ["chicken", "beef", "mutton", "fish","Prons"];
    const bakery = ["brown bread","mango juice","mineral water" ,"eggs","Cake","soda", "Pastry", "Cookies","cup cake"," donut","Biscuits", "Donut", "Croissant", "Muffin", "Cupcake", "Brownie", "Pie", "Bagel", "Bun", "Tart", "Rusk"];

    if (dairy.any((e) => text.contains(e))) return "Dairy";
    if (fruits.any((e) => text.contains(e))) return "Fruits";
    if (vegetables.any((e) => text.contains(e))) return "Vegetables";
    if (meat.any((e) => text.contains(e))) return "Meat";
    if (bakery.any((e) => text.contains(e))) return "Bakery";
    return "UNKNOWN";
  }

  // ================================
  // 🤖 3. AI FALLBACK CLASSIFIER
  // ================================
  static Future<String> classifyWithAI(String item) async {
    final response = await http.post(
      Uri.parse("https://api.openai.com/v1/chat/completions"),
      headers: {
        "Authorization": "Bearer ${apiKey.trim()}",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "model": "gpt-4o-mini",
        "messages": [
          {
            "role": "user",
            "content":
                "Classify this item into ONE category only: "
                "Fruits, Vegetables, Dairy, Meat, Bakery, Uncategorized.\n$item"
          }
        ]
      }),
    );

    final data = jsonDecode(response.body);

    return data["choices"][0]["message"]["content"]
        .toString()
        .trim();
  }

  // ================================
  // 🚀 4. MAIN HYBRID FUNCTION
  // ================================
  static Future<List<Map<String, String>>> hybridParse(String text) async {
  List<Map<String, String>> result = [];

  final lines = text.split("\n");

  for (String raw in lines) {
    String item = cleanText(raw);

    print("RAW: $raw");

    // 🚫 Skip empty
    if (item.isEmpty) continue;

    // 🚫 Skip receipt junk
    if (item.contains("total") ||
        item.contains("cash") ||
        item.contains("change")) {
      continue;
    }

    // 🚫 Remove prices
    item = item.replaceAll(RegExp(r'\d+\.\d+'), '').trim();

    // 🚫 Remove quantities
    item = item.replaceAll(RegExp(r'^\d+\s*'), '').trim();

    if (item.isEmpty) continue;
    // 🚫 Reject number-only lines
if (RegExp(r'^[0-9.\s]+$').hasMatch(item)) {
  continue;
}

    // 📦 RULE-BASED CATEGORY
    String category = getCategoryByRules(item);

    // If no match
    if (category == "UNKNOWN") {
      category = "Uncategorized";
    }

    print("ADDING: $item -> $category");

    result.add({
      "name": item,
      "category": category,
    });
  }

  print("FINAL RESULT: $result");

  return result;
}
}