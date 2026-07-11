import 'package:flutter/material.dart';
import '../services/notification_service.dart';
import 'category_screen.dart';
import 'recipes_screen.dart';
import 'alert_screen.dart';
import 'receipt_preview_screen.dart';
import 'chatbot_screen.dart';
import 'package:provider/provider.dart';
import '../providers/item_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'dart:io';
import '../services/ai_service.dart';
import '../services/gemini_service.dart';

Map<String, List<Map<String, String>>> categoryItems = {
  "Fruits": [ ],
  "Vegetables": [ ],
  "Dairy": [],
  "Meat": [],
  "Bakery": [],
  "Uncategorized": [],
 };
 List<Map<String, String>> tempItems = [];
 class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
@override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  Widget aiRecipeSection() {

  return Stack(

   alignment: Alignment.center,

    children: [

      // 🔥 BACKGROUND IMAGE
      Container(

        height: 230,
        width: double.infinity,

        margin: const EdgeInsets.only(top: 20),

        decoration: BoxDecoration(

          borderRadius: BorderRadius.circular(20),

          image: const DecorationImage(
            image: AssetImage(
              "assets/recipi.png",
            ),

            fit: BoxFit.cover,
          ),
        ),
      ),

    
      
      // 🔥 AI SEARCH BAR
      Positioned(
bottom: 10,
        child: Container(

          width: 300,
          height: 55,

          padding: const EdgeInsets.symmetric(
            horizontal: 18,
          ),

          decoration: BoxDecoration(

            color: Colors.white,

            borderRadius:
                BorderRadius.circular(40),
          ),

          child: Row(

            children: [

              const Expanded(

                child: Text(

                  "What's on your mind today?",

                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 15,
                  ),
                ),
              ),

              // ✨ AI ICON
             Container(
  height: 38,
  width: 38,
  decoration: BoxDecoration(
    color: Colors.orange,
    borderRadius: BorderRadius.circular(20),
  ),

  child: InkWell(
    onTap: () {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),

        builder: (sheetContext) {
          final TextEditingController controller = TextEditingController();

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              left: 16,
              right: 16,
              top: 16,
            ),

            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                const Text(
                  "What's on your mind? 🍳",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    hintText: "e.g. eggs, milk, bread",
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 10),

                ElevatedButton(
  onPressed: () async {

    final input = controller.text
        .split(",")
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final result = await GeminiService.getRecipes(input);

    if (!context.mounted) return;

    Navigator.pop(sheetContext);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("AI Recipe 🍳"),
        content: SingleChildScrollView(
          child: Text(result),
        ),
      ),
    );
  },
  child: const Text("Generate"),
)
              ],
            ),
          );
        },
      );
    },

    child: const Icon(
      Icons.auto_awesome,
      color: Colors.white,
      size: 20,
    ),
  ),
),
            ],
          ),
        ),
      ),
    ],
  );
}
 @ override
  void initState() {
  super.initState();

  final provider =
      Provider.of<ItemProvider>(
    context,
    listen: false,
  );

  startDailyCheck(provider);
}

  void startDailyCheck(ItemProvider provider) {

  Future.doWhile(() async {

    DateTime now = DateTime.now();

    // ⏰ 11 PM check
    if (now.hour == 23 && now.minute == 0) {

      NotificationService.showDailyExpiryCheck(
        provider.categoryItems.values
            .expand((e) => e)
            .toList(),
      );
    }

    await Future.delayed(
      const Duration(minutes: 1),
    );

    return true;
  });
}
  
  final ImagePicker picker = ImagePicker();
File? receiptImage;

Future<void> takeReceipt(ImageSource source) async {
  final pickedFile = await picker.pickImage(source: source);

  if (pickedFile == null) return;

  setState(() {
    receiptImage = File(pickedFile.path);
  });
  ScaffoldMessenger.of(context).showSnackBar(
  const SnackBar(
    content: Text("Receipt scanned successfully ✅"),
    backgroundColor: Colors.green,
  ),
);

  extractTextFromImage(receiptImage!);
}

Future<void> extractTextFromImage(File image) async {
  final inputImage = InputImage.fromFile(image);

  final textRecognizer = TextRecognizer();
  final RecognizedText result =
      await textRecognizer.processImage(inputImage);

  textRecognizer.close();

  parseReceipt(result.text);
}
DateTime getExpiryDate(String category) {
  DateTime now = DateTime.now();

  switch (category.toLowerCase()) {
    case "fruits":
      return now.add(const Duration(days: 4));

    case "vegetables":
      return now.add(const Duration(days: 5));

    case "milk":
    case "dairy":
      return now.add(const Duration(days: 5));

    case "yogurt":
      return now.add(const Duration(days: 4));

    case "cheese":
      return now.add(const Duration(days: 12));

    case "meat":
      return now.add(const Duration(days: 3));

    case "bakery":
      return now.add(const Duration(days: 3));

    default:
      return now.add(const Duration(days: 5));
  }
}
  
Future<void> parseReceipt(String text) async {
  
  tempItems.clear();

  try {
final aiItems = await AIService.hybridParse(text);
    for (var item in aiItems) {
      tempItems.add({
        "name": item["name"] ?? "",
        "category": item["category"] ?? "Uncategorized",
        "amount": "1",
       "expiryDate": getExpiryDate(item["category"] ?? "Uncategorized")
    .toString()
    .split(" ")[0],
      });
    }

    if (!mounted) return;

    if (tempItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No items detected ❌")),
      );
      return;
    }

    // ✅ SUCCESS POPUP
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Scan Complete 🤖"),
        content: const Text("Review your items"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ReceiptPreviewScreen(items: tempItems),
                ),
              );
            },
            child: const Text("View"),
          ),
        ],
      ),
    );
  } catch (e) {
  print("AI ERROR: $e"); // 👈 VERY IMPORTANT

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text("AI failed: $e")),
  );
}
}
void saveItem(String category, String name) {
  Provider.of<ItemProvider>(context, listen: false).addItem(
    category,
    {
      "name": name,
      "amount": "1",
      "category": category,
    
    },
  );
}
Future<void> addItemFromReceipt(String name) async {
  try {
    // 🧠 Ask AI for category of single item
final result = await AIService.hybridParse(name);
    String category = "Uncategorized";

    if (result.isNotEmpty && result[0]["category"] != null) {
      category = result[0]["category"]!;
    }

    saveItem(category, name);
  } catch (e) {
    // fallback if AI fails
    saveItem("Uncategorized", name);
  }
}

  // ✅ SEARCH BAR (NOW FUNCTIONAL)
  Widget searchBar() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: (value) {
                Provider.of<ItemProvider>(context, listen: false)
                    .searchItems(value);
              },
              decoration: InputDecoration(
                hintText: "Search items...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.orange,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: Colors.orange,
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
  icon: const Icon(Icons.camera_alt),
  onPressed: () {
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text("Select Option"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text("Camera"),
              onTap: () {
                Navigator.pop(context);
                takeReceipt(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text("Gallery"),
              onTap: () {
                Navigator.pop(context);
                takeReceipt(ImageSource.gallery);
              },
            ),
          ],
        ),
      );
    },
  );
},
)
          )
        ]
      ),
    );
  }

  Widget categoryCard(String title, String imagePath) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CategoryDetailScreen(
              categoryName: title,
              items: Provider.of<ItemProvider>(context, listen: false)
                      .categoryItems[title] ??
                  [],
            ),
          ),
        );
      },
      child: Column(
        children: [
        Container(
  width: 90,
  height: 70,
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(15),
  ),
  child: Stack(
    children: [ 
      // 🔶 Background color (visible)
    Container(
  width: 90,
  height: 70,
  decoration: BoxDecoration(
    color: Colors.orange.shade200,
    borderRadius: BorderRadius.circular(15),
  ),
  child: ClipRRect(
    borderRadius: BorderRadius.circular(15),
    child: Image.asset(
      imagePath,
      fit: BoxFit.cover,
    ),
  ),
),
          const SizedBox(height: 6),
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 13)),
        ],
        )
        ),
        ] 
    ),
      );
    

        
  }
  Widget categoryListTile(String title, String imagePath) {
  return GestureDetector(
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CategoryDetailScreen(
            categoryName: title,
            items: Provider.of<ItemProvider>(context, listen: false)
                    .categoryItems[title] ??
                [],
          ),
        ),
      );
    },
    child: Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
  contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
  leading: ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: Image.asset(
      imagePath,
      width: 120,
      height: 60,
      fit: BoxFit.cover,
    ),
  ),
  title: Text(
    title,
    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
  ),
  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
),
    ),
  );
}


  @override
  Widget build(BuildContext context) {
    @override

    final provider = Provider.of<ItemProvider>(context);


    return Scaffold(
      appBar: AppBar(
        title: const Text("ShelfLife"),
        backgroundColor: Colors.orange,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ChatbotScreen(),
            ),
          );
        },
        backgroundColor: Colors.orange,
        icon: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
        label: const Text(
          'AI Chat',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            searchBar(),

            const Text("Categories",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),

         provider.isSearching
    ? provider.searchResults.isEmpty
        ? const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                "No results found ❌",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          )
        : Column(
            children: provider.searchResults.map((item) {
              return GestureDetector(
                onTap: () {
                  // 🔥 OPEN SAME CATEGORY SCREEN LOGIC

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CategoryDetailScreen(
                        categoryName: item["category"] ?? "",
                        items: Provider.of<ItemProvider>(context, listen: false)
                                .categoryItems[item["category"]] ??
                            [],
                      ),
                    ),
                  );
                },
                child: Card(
                  color:  const Color.fromARGB(255, 236, 154, 119),
                  child: ListTile(
                    title: Text(item["name"] ?? ""),
                    subtitle: Text(
                      "${item["category"]} • ${item["amount"]} • ${item["expiryDate"]}",
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios,color: Color.fromARGB(255, 243, 245, 242),),
                  ),
                ),
              );
            }).toList(),
          )
    : Column(
        children: [
          categoryListTile("Fruits", "assets/fruit.png"),
          categoryListTile("Vegetables", "assets/veg.png"),
          categoryListTile("Dairy", "assets/milk.png"),
          categoryListTile("Bakery", "assets/bakery.png"),
          categoryListTile("Meat", "assets/meat.png"),
      
          aiRecipeSection(),
        ],
  
      ),
          ],
        ),
      ),
          
     bottomNavigationBar: BottomNavigationBar(
  type: BottomNavigationBarType.fixed,
  currentIndex: _selectedIndex,
  selectedItemColor: Colors.orange,
  unselectedItemColor: Colors.grey,
  showUnselectedLabels: true,

  onTap: (index) {
    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const RecipesScreen(),
        ),
      ).then((_) => setState(() => _selectedIndex = 0));
    } else if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AlertScreen(
            categoryItems: provider.categoryItems,
          ),
        ),
      ).then((_) => setState(() => _selectedIndex = 0));
    } else if (index == 3) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ChatbotScreen(),
        ),
      ).then((_) => setState(() => _selectedIndex = 0));
    } else {
      setState(() => _selectedIndex = index);
    }
  },

  items: const [

    BottomNavigationBarItem(
      icon: Icon(Icons.home),
      label: "Home",
    ),

    BottomNavigationBarItem(
      icon: Icon(Icons.menu_book_rounded),
      label: "Recipes",
    ),

    BottomNavigationBarItem(
      icon: Icon(Icons.notification_add),
      label: "Alert",
    ),

    BottomNavigationBarItem(
      icon: Icon(Icons.chat_bubble_outline_rounded),
      label: "AI Chat",
    ),
  ],
)
    
    );
  }
}