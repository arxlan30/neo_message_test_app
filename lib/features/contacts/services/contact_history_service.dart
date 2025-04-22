import 'package:flutter/material.dart';
import 'package:neo_messaging_app/models/contact_model/contact_history.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ContactHistoryService with ChangeNotifier {
  static const _searchHistoryKey = 'search_history';
  List<ContactHistory> _contactHistory = [];

  ContactHistoryService() {
    _loadSearchHistory();
  }

  List<ContactHistory> get history => _contactHistory;

  Future<void> _loadSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? history = prefs.getStringList(_searchHistoryKey);
    if (history != null) {
      _contactHistory =
          history.map((entry) => ContactHistory.fromJson(entry)).toList();
    }
    notifyListeners();
  }

  Future<void> saveToSearchHistory(String contactId) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    final newEntry = ContactHistory(id: contactId, dateAccessed: now);

    List<String>? history = prefs.getStringList(_searchHistoryKey);
    history ??= [];

    // Remove existing entry with the same id if any.
    history.removeWhere((entry) {
      final searchHistory = ContactHistory.fromJson(entry);
      return searchHistory.id == contactId;
    });

    // Add the new entry to the beginning of the list.
    history.insert(0, newEntry.toJson());

    // Save the updated history back to SharedPreferences.
    await prefs.setStringList(_searchHistoryKey, history);

    _contactHistory =
        history.map((entry) => ContactHistory.fromJson(entry)).toList();
    notifyListeners();
  }

  Future<void> clearSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_searchHistoryKey);
    _contactHistory = [];
    notifyListeners();
  }
}
