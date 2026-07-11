import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/item_provider.dart';

class AlertScreen extends StatelessWidget {
final Map<String, List<Map<String, String>>> categoryItems;

const AlertScreen({super.key, required this.categoryItems});

Color getExpiryColor(String expiryDate) {
DateTime now = DateTime.now();
DateTime expiry = DateTime.parse(expiryDate);
int diff = expiry.difference(now).inDays;

if (diff >= 3) return Colors.green;
if (diff >= 0) return Colors.orange;
return Colors.red;
}

String getExpiryStatus(String expiryDate) {
DateTime now = DateTime.now();
DateTime expiry = DateTime.parse(expiryDate);

if (expiry.isBefore(now)) return "Expired";
if (expiry.difference(now).inDays <= 3) return "Expiring soon";
return "Fresh";
}

@override
Widget build(BuildContext context) {
final provider = Provider.of<ItemProvider>(context);

List<Map<String, String>> allItems = [];

provider.categoryItems.forEach((category, items) {
for (var item in items) {
allItems.add({
"category": category,
"name": item["name"]!,
"expiryDate": item["expiryDate"]!,
"amount": item["amount"] ?? "",
});
}
});

allItems.sort((a, b) =>
DateTime.parse(a["expiryDate"]!).compareTo(DateTime.parse(b["expiryDate"]!)));

return Scaffold(
appBar: AppBar(
title: const Text("Expiry Alerts"),
backgroundColor: Colors.orange,
),
body: Container(
decoration: const BoxDecoration(
gradient: LinearGradient(
colors: [Color(0xFFFFF3E0), Color(0xFFFFFFFF)],
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
),
),
padding: const EdgeInsets.all(12),
child: allItems.isEmpty
? const Center(
child: Text(
"No items to alert! 🟢",
style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
),
)
: GridView.builder(
itemCount: allItems.length,
gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
crossAxisCount: 2,
crossAxisSpacing: 12,
mainAxisSpacing: 20,
childAspectRatio: 4 / 4,
),
itemBuilder: (context, index) {
var item = allItems[index];
Color statusColor = getExpiryColor(item["expiryDate"]!);
String statusText = getExpiryStatus(item["expiryDate"]!);

return Container(
decoration: BoxDecoration(
color: statusColor.withOpacity(0.2),
borderRadius: BorderRadius.circular(15),
border: Border.all(color: statusColor, width: 2),
),
padding: const EdgeInsets.all(12),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
Icon(
statusColor == Colors.red
? Icons.warning
: statusColor == Colors.orange
? Icons.access_time
: Icons.check_circle,
color: statusColor,
),
const SizedBox(width: 6),
Text(
statusText,
style: TextStyle(
fontWeight: FontWeight.bold,
color: statusColor,
fontSize: 14),
),
],
),
const SizedBox(height: 8),
Text(
item["name"]!,
style: const TextStyle(
fontWeight: FontWeight.bold, fontSize: 16),
),
const SizedBox(height: 4),
Text("Category: ${item["category"]}"),
Text("Amount: ${item["amount"]}"),
Text("Expiry: ${item["expiryDate"]}"),
],
),
);
},
),
),
);
}
}