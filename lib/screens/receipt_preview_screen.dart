import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/item_provider.dart';

class ReceiptPreviewScreen extends StatefulWidget {
  final List<Map<String, String>> items;

  const ReceiptPreviewScreen({super.key, required this.items});

  @override
  State<ReceiptPreviewScreen> createState() =>
      _ReceiptPreviewScreenState();
}

class _ReceiptPreviewScreenState
    extends State<ReceiptPreviewScreen> {

  late List<Map<String, String>> items;

  @override
  void initState() {
    super.initState();
    items = widget.items;
  }

  // =========================
  // ❌ DELETE ITEM
  // =========================
  void deleteItem(int index) {
    setState(() {
      items.removeAt(index);
    });
  }

  // =========================
  // ✏️ EDIT ITEM
  // =========================
  void editItem(int index) {

    TextEditingController nameController =
        TextEditingController(text: items[index]["name"]);

    TextEditingController categoryController =
        TextEditingController(text: items[index]["category"]);

    TextEditingController amountController =
        TextEditingController(text: items[index]["amount"]);

    TextEditingController expiryController =
        TextEditingController(text: items[index]["expiryDate"]);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Edit Item"),

        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: "Item Name",
                ),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: categoryController,
                decoration: const InputDecoration(
                  labelText: "Category",
                ),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: amountController,
                decoration: const InputDecoration(
                  labelText: "Amount",
                ),
              ),

              const SizedBox(height: 10),

              TextField(
                controller: expiryController,
                decoration: const InputDecoration(
                  labelText: "Expiry Date",
                ),
              ),
            ],
          ),
        ),

        actions: [

          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text("Cancel"),
          ),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
            onPressed: () {

              setState(() {
                items[index]["name"] = nameController.text;
                items[index]["category"] =
                    categoryController.text;
                items[index]["amount"] =
                    amountController.text;
                items[index]["expiryDate"] =
                    expiryController.text;
              });

              Navigator.pop(context);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  // =========================
  // ✅ CONFIRM SAVE
  // =========================
  void confirmItems() {

    final provider =
        Provider.of<ItemProvider>(context, listen: false);

    for (var item in items) {
      provider.addItem(item["category"]!, item);
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),

        title: const Row(
          children: [
            Icon(Icons.check_circle,
                color: Colors.green),
            SizedBox(width: 10),
            Text("Success"),
          ],
        ),

        content: const Text(
          "Items saved successfully ✅",
          style: TextStyle(fontSize: 16),
        ),

        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
            onPressed: () {

              Navigator.pop(context);

              Navigator.popUntil(
                context,
                (route) => route.isFirst,
              );
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: const Text("Review Items"),
        backgroundColor: Colors.orange,
      ),

      body: Column(
        children: [

          // =========================
          // ✅ BUTTON AT TOP
          // =========================
          Padding(
            padding: const EdgeInsets.all(12),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                minimumSize:
                    const Size(double.infinity, 50),
              ),
              onPressed: confirmItems,
              child: const Text(
                "Confirm & Save",
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),

          // =========================
          // 📋 ITEM LIST
          // =========================
          Expanded(
            child: ListView.builder(
              itemCount: items.length,

              itemBuilder: (context, index) {

                final item = items[index];

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),

                  child: ListTile(

                    title: Text(
                      item["name"] ?? "",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    subtitle: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [

                        Text(
                          "Category: ${item["category"]}",
                        ),

                        Text(
                          "Amount: ${item["amount"]}",
                        ),

                        Text(
                          "Expiry: ${item["expiryDate"]}",
                        ),
                      ],
                    ),

                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [

                        // ✏️ EDIT
                        IconButton(
                          icon: const Icon(
                            Icons.edit,
                            color: Colors.blue,
                          ),
                          onPressed: () =>
                              editItem(index),
                        ),

                        // ❌ DELETE
                        IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.red,
                          ),
                          onPressed: () =>
                              deleteItem(index),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}