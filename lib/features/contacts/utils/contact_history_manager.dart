// import 'package:shared_preferences/shared_preferences.dart';
//
// import '../../../models/contact_model/contact_history.dart';
//
// class ContactHistoryManager {
//   static const _searchHistoryKey = 'search_history';
//
//   /// Save a contact to history.
//   Future<void> saveToSearchHistory(int contactId) async {
//     final prefs = await SharedPreferences.getInstance();
//     final now = DateTime.now().millisecondsSinceEpoch;
//     final newEntry = ContactHistory(id: contactId, dateAccessed: now);
//
//     List<String>? history = prefs.getStringList(_searchHistoryKey);
//     history ??= [];
//
//     // Remove existing entry with the same contactId if exists.
//     history.removeWhere((entry) {
//       final searchHistory = ContactHistory.fromJson(entry);
//       return searchHistory.id == contactId;
//     });
//
//     // Add the new entry to the beginning of the list.
//     history.insert(0, newEntry.toJson());
//
//     // Save the updated history back to SharedPreferences.
//     await prefs.setStringList(_searchHistoryKey, history);
//   }
//
//   // Gets contact history from shared preferences.
//   Future<List<ContactHistory>> getSearchHistory() async {
//     final prefs = await SharedPreferences.getInstance();
//     List<String>? history = prefs.getStringList(_searchHistoryKey);
//     if (history == null) {
//       return [];
//     }
//     return history.map((entry) => ContactHistory.fromJson(entry)).toList();
//   }
//
//   // Clears contact history.
//   Future<void> clearSearchHistory() async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.remove(_searchHistoryKey);
//   }
// }
