import 'package:flutter/material.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_database.dart';

import '../../../models/user_model.dart';

class ContactProfilePicture extends StatelessWidget {
  final User contact;

  const ContactProfilePicture({super.key, required this.contact});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor: Colors.primaries[contact.name!.length % Colors.primaries.length],
      child: contact.image!.isNotEmpty
          ? Image.network(contact.image!)
          : Text(
              contact.name![0].toUpperCase(),
              style: const TextStyle(color: Colors.white),
            ),
    );
  }
}
