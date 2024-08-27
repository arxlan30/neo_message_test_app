import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:equatable/equatable.dart';

/// Email address model for a [Contact].
class Email extends Equatable {
  final String address;
  final String? label;

  const Email({required this.address, this.label = ''});

  Map<String, dynamic> toMap() {
    return {
      'address': address,
      'label': label,
    };
  }

  factory Email.fromMap(Map<String, dynamic> map) {
    return Email(
      address: map['address'],
      label: map['label'],
    );
  }

  @override
  List<Object?> get props => [address, label];
}

// Store a List of [Email] as strings.
class EmailListConverter extends TypeConverter<List<Email>, String> {
  const EmailListConverter();

  /// Converts email addresses (a JSON string) of a contact to [List]<[Email]>.
  @override
  List<Email> fromSql(String fromDb) {
    final List<dynamic> decoded = jsonDecode(fromDb);
    return decoded
        .map((item) => Email.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  /// Returns the JSON-string representation of a [List]<[Email]>.
  @override
  String toSql(List<Email> value) {
    return jsonEncode(value.map((email) => email.toMap()).toList());
  }
}
