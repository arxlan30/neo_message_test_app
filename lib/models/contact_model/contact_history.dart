import 'dart:convert';

/// Model for an entry in contact history.
class ContactHistory {
  final String id;
  final int dateAccessed;

  ContactHistory({required this.id, required this.dateAccessed});

  // Convert a ContactHistory object to a JSON string
  String toJson() {
    return jsonEncode(toMap());
  }

  // Convert a ContactHistory object to a Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'dateAccessed': dateAccessed,
    };
  }

  // Create a ContactHistory object from a JSON string
  factory ContactHistory.fromJson(String jsonString) {
    final Map<String, dynamic> data = jsonDecode(jsonString);
    return ContactHistory(
      id: data['id'],
      dateAccessed: data['dateAccessed'],
    );
  }

  // Create a ContactHistory object from a Map
  factory ContactHistory.fromMap(Map<String, dynamic> data) {
    return ContactHistory(
      id: data['id'],
      dateAccessed: data['dateAccessed'],
    );
  }
}
