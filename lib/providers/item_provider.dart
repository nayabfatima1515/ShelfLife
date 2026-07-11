
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../services/notification_service.dart';

class ItemProvider extends ChangeNotifier {

  // ✅ Hive box
  final Box box = Hive.box('itemsBox');

  Map<String, List<Map<String, String>>> _categoryItems = {
    "Fruits": [],
    "Vegetables": [],
    "Dairy": [],
    "Meat": [],
    "Bakery": [],
   
  };
  void checkExpiryAlerts() {

  DateTime now = DateTime.now();

  int notificationId = 0;

  _categoryItems.forEach((category, items) {

    for (var item in items) {

      DateTime expiry =
          DateTime.parse(item["expiryDate"]!);

      int daysLeft =
          expiry.difference(now).inDays;

      // ⚠️ EXPIRING SOON
      if (daysLeft <= 2 && daysLeft >= 0) {

        NotificationService.scheduleNotification(
          id: notificationId++,
          title: "Expiring Soon ⚠️",
          body:
              "${item["name"]} expires in $daysLeft day(s). Use it soon!",
        );
      }

      // ❌ EXPIRED
      if (daysLeft < 0) {

        NotificationService.scheduleNotification(
          id: notificationId++,
          title: "Expired Item ❌",
          body:
              "${item["name"]} has expired. Remove it.",
        );
      }
    }
  });
}

  // 🔍 SEARCH STATE
  List<Map<String, String>> _searchResults = [];
  bool _isSearching = false;

  // GETTERS
  Map<String, List<Map<String, String>>> get categoryItems => _categoryItems;
  List<Map<String, String>> get searchResults => _searchResults;
  bool get isSearching => _isSearching;

  // ✅ Constructor
  ItemProvider() {
    loadData();
  }

  // ✅ LOAD DATA
  void loadData() {
    final storedData = box.get('items');

    if (storedData != null) {
      _categoryItems = Map<String, List<Map<String, String>>>.from(
        storedData.map(
          (key, value) => MapEntry(
            key,
            List<Map<String, String>>.from(
              value.map((item) => Map<String, String>.from(item)),
              
            ),
          ),
        ),
      );
      checkExpiryAlerts();
      NotificationService.scheduleNotification(
  id: 999,
  title: "ShelfLife Reminder ⚠️",
  body: "Check your expiring food items today",
);
    }

    notifyListeners();
  }

  // ✅ SAVE DATA
  void saveData() {
    box.put('items', _categoryItems);
  }

  // ✅ INITIAL DATA
  void setInitialData(Map<String, List<Map<String, String>>> data) {
    _categoryItems = data;
    saveData();
    notifyListeners();
  }

  // ➕ ADD ITEM
  void addItem(String category, Map<String, String> item) {
  _categoryItems[category]?.add(item);

  saveData();

  checkExpiryAlerts(); // ✅ ADD THIS

  notifyListeners();
}

  // ✏️ EDIT ITEM
 void editItem(String category, int index, Map<String, String> item) {

  _categoryItems[category]![index] = item;

  saveData();

  checkExpiryAlerts(); // ✅ ADD THIS

  notifyListeners();
}
  // ❌ DELETE ITEM
  void deleteItem(String category, int index) {
    _categoryItems[category]?.removeAt(index);
    saveData();
    notifyListeners();
  }

  // 🔍 FIXED SEARCH FUNCTION
  void searchItems(String query) {
    if (query.isEmpty) {
      _isSearching = false;
      _searchResults = [];
      notifyListeners();
      return;
    }

    _isSearching = true;

    List<Map<String, String>> allItems = [];

    // combine all categories safely
    _categoryItems.forEach((cat, items) {
      for (var item in items) {
        allItems.add({
          "name": item["name"] ?? "",
          "amount": item["amount"] ?? "",
          "expiryDate": item["expiryDate"] ?? "",
          "category": cat,
        });
      }
    });

    // filter logic
    _searchResults = allItems.where((item) {
      final name = item["name"]!.toLowerCase();
      final amount = item["amount"]!.toLowerCase();
      final category = item["category"]!.toLowerCase();

      return name.contains(query.toLowerCase()) ||
          amount.contains(query.toLowerCase()) ||
          category.contains(query.toLowerCase());
    }).toList();

    notifyListeners();
  }
}