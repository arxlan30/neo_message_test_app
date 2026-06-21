import 'package:flutter/material.dart';
import '../../../models/user_model.dart';
import '../../../widgets/neo_media_image.dart';

class ContactProfilePicture extends StatelessWidget {
  final User contact;

  const ContactProfilePicture({super.key, required this.contact});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor:
          Colors.primaries[contact.name!.length % Colors.primaries.length],
      child: contact.image!.isNotEmpty
          ? ClipOval(
              child: NeoMediaImage(
                remotePath: contact.image!.trim(),
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              ),
            )
          : Text(
              contact.name![0].toUpperCase(),
              style: const TextStyle(color: Colors.white),
            ),
    );
  }
}
