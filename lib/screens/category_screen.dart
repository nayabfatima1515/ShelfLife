import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/item_provider.dart';

class CategoryDetailScreen extends StatefulWidget {
final String categoryName;
final List<Map<String, String>> items;

const CategoryDetailScreen({
super.key,
required this.categoryName,
required this.items,
});

@override
State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
late List<Map<String, String>> items;

@override
void initState() {
super.initState();
items = List.from(widget.items);
}

Color getExpiryColor(String expiryDate) {
DateTime now = DateTime.now();
DateTime expiry = DateTime.parse(expiryDate);
int diff = expiry.difference(now).inDays;

if (diff >= 3) return Colors.green;
if (diff >= 0) return Colors.orange;
return Colors.red;
}

void addItem() {
TextEditingController nameController = TextEditingController();
TextEditingController amountController = TextEditingController();
TextEditingController expiryController = TextEditingController();

showDialog(
context: context,
builder: (_) => AlertDialog(
title: const Text("Add Item"),
content: Column(
mainAxisSize: MainAxisSize.min,
children: [
TextField(controller: nameController, decoration: const InputDecoration(labelText: "Name")),
TextField(controller: amountController, decoration: const InputDecoration(labelText: "Amount")),
TextField(
controller: expiryController,
readOnly: true,
decoration: const InputDecoration(
labelText: "Expiry Date",
suffixIcon: Icon(Icons.calendar_today),
),
onTap: () async {
DateTime? pickedDate = await showDatePicker(
context: context,
initialDate: DateTime.now(),
firstDate: DateTime(2020),
lastDate: DateTime(2100),
);

if (pickedDate != null) {
expiryController.text =
"${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
}
},
),
],
),
actions: [
TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
ElevatedButton(
onPressed: () {
if (nameController.text.isNotEmpty &&
amountController.text.isNotEmpty &&
expiryController.text.isNotEmpty) {

setState(() {
items.add({
"name": nameController.text,
"amount": amountController.text,
"expiryDate": expiryController.text,
});
});

Provider.of<ItemProvider>(context, listen: false).addItem(
widget.categoryName,
{
"name": nameController.text,
"amount": amountController.text,
"expiryDate": expiryController.text,
},
);

Navigator.pop(context);
}
},
child: const Text("Add"),
),
],
),
);
}

void editItem(int index) {
TextEditingController nameController = TextEditingController(text: items[index]["name"]);
TextEditingController amountController = TextEditingController(text: items[index]["amount"]);
TextEditingController expiryController = TextEditingController(text: items[index]["expiryDate"]);

showDialog(
context: context,
builder: (_) => AlertDialog(
title: const Text("Edit Item"),
content: Column(
mainAxisSize: MainAxisSize.min,
children: [
TextField(controller: nameController, decoration: const InputDecoration(labelText: "Name")),
TextField(controller: amountController, decoration: const InputDecoration(labelText: "Amount")),
TextField(
controller: expiryController,
readOnly: true,
decoration: const InputDecoration(
labelText: "Expiry Date",
suffixIcon: Icon(Icons.calendar_today),
),
onTap: () async {
DateTime? pickedDate = await showDatePicker(
context: context,
initialDate: DateTime.now(),
firstDate: DateTime(2020),
lastDate: DateTime(2100),
);

if (pickedDate != null) {
expiryController.text =
"${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
}
},
),
],
),
actions: [
TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
ElevatedButton(
onPressed: () {

setState(() {
items[index]["name"] = nameController.text;
items[index]["amount"] = amountController.text;
items[index]["expiryDate"] = expiryController.text;
});

Provider.of<ItemProvider>(context, listen: false).editItem(
widget.categoryName,
index,
{
"name": nameController.text,
"amount": amountController.text,
"expiryDate": expiryController.text,
},
);

Navigator.pop(context);
},
child: const Text("Save"),
),
],
),
);
}

void deleteItem(int index) {
setState(() {
items.removeAt(index);
});

Provider.of<ItemProvider>(context, listen: false)
.deleteItem(widget.categoryName, index);
}

@override
Widget build(BuildContext context) {

return Scaffold(
appBar: AppBar(
title: Text(widget.categoryName,),
backgroundColor:Color.fromARGB(255, 245, 227, 168),
actions: [
IconButton(
onPressed: addItem,
icon: const Icon(Icons.add),
)
],
),
body: Container(
decoration: const BoxDecoration(
gradient: LinearGradient(
colors: [ Color(0xFFFFC371),
Color(0xFFFF5F6D),],
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
),
),
child:items.isEmpty
? const Center(child: Text("No items yet. Tap + to add.", style: TextStyle(fontSize: 16)))
: ListView.builder(
padding: const EdgeInsets.all(16),
itemCount: items.length,
itemBuilder: (_, index) {
var item = items[index];
Color expiryColor = getExpiryColor(item["expiryDate"]!);

return Card(
margin: const EdgeInsets.only(bottom: 12),
child: ListTile(
title: Text(item["name"]!, style: const TextStyle(fontWeight: FontWeight.bold)),
subtitle: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const SizedBox(height: 4),
Text("Amount: ${item["amount"]}"),
Text("Expiry: ${item["expiryDate"]}"),
const SizedBox(height: 6),
Container(
height: 5,
width: double.infinity,
color: expiryColor,
),
],
),
trailing: Row(
mainAxisSize: MainAxisSize.min,
children: [
IconButton(
onPressed: () => editItem(index),
icon: const Icon(Icons.edit, color: Colors.blue),
),
IconButton(
onPressed: () => deleteItem(index),
icon: const Icon(Icons.delete, color: Colors.red),
),
],
),
),
);
},
)),
);
}
}