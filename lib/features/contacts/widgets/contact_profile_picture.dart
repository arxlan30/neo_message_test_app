import 'package:flutter/material.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_database.dart';

class ContactProfilePicture extends StatelessWidget {
  final Contact contact;

  const ContactProfilePicture({super.key, required this.contact});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor: Colors.primaries[contact.id! % Colors.primaries.length],
      child: contact.profilePicture.isNotEmpty
          ? Image.network(contact.profilePicture)
          : Text(
              contact.firstName[0].toUpperCase(),
              style: const TextStyle(color: Colors.white),
            ),
    );
  }
}
