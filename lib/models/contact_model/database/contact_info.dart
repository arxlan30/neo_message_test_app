import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:equatable/equatable.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_email.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_phone.dart';

enum ContactInfoType { phone, email }

/// Represents a contact info object.
class ContactInfo extends Equatable {
  final ContactInfoType type;

  /// This can be either [Phone] or [Email]
  final dynamic value;

  const ContactInfo({required this.type, required this.value});

  Map<String, dynamic> toMap() {
    return {
      'type': type.toString(),
      'value':
          value is Phone ? (value as Phone).toMap() : (value as Email).toMap(),
    };
  }

  factory ContactInfo.fromMap(Map<String, dynamic> map) {
    return ContactInfo(
      type:
          ContactInfoType.values.firstWhere((e) => e.toString() == map['type']),
      value: map['type'] == ContactInfoType.phone.toString()
          ? Phone.fromMap(map['value'])
          : Email.fromMap(map['value']),
    );
  }

  @override
  List<Object?> get props => [type, value];
}

class ContactInfoConverter extends TypeConverter<ContactInfo, String> {
  const ContactInfoConverter();

  @override
  ContactInfo fromSql(String fromDb) {
    final Map<String, dynamic> map = jsonDecode(fromDb);
    return ContactInfo.fromMap(map);
  }

  @override
  String toSql(ContactInfo value) {
    return jsonEncode(value.toMap());
  }
}
