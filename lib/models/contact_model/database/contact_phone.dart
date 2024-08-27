import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:equatable/equatable.dart';

/// Phone number model for a [Contact].
class Phone extends Equatable {
  final String number;
  final String? label;
  final int? countryCode;

  const Phone(
      {required this.number, this.label = '', required this.countryCode});

  Map<String, dynamic> toMap() {
    return {
      'number': number,
      'label': label,
      'countryCode': countryCode,
    };
  }

  factory Phone.fromMap(Map<String, dynamic> map) {
    return Phone(
      number: map['number'],
      label: map['label'],
      countryCode: map['countryCode'],
    );
  }

  @override
  List<Object?> get props => [number, label, countryCode];
}

class PhoneListConverter extends TypeConverter<List<Phone>, String> {
  const PhoneListConverter();

  /// Converts phone numbers (a JSON string) of a contact to [List]<[Phone]>.
  @override
  List<Phone> fromSql(String fromDb) {
    final List<dynamic> decoded = jsonDecode(fromDb);
    return decoded
        .map((item) => Phone.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  /// Returns the JSON-string representation of a [List]<[Phone]>.
  @override
  String toSql(List<Phone> value) {
    return jsonEncode(value.map((phone) => phone.toMap()).toList());
  }
}
