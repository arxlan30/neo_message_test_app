import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_database.dart';

import '../../../models/user_model.dart';
import '../../../services/state_service.dart';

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
              child: CachedNetworkImage(
              imageUrl:
                  "${StateService.windowsIpAddress!.trim()}:8080/media?url=${contact.image!.trim()}",
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              placeholder: (context, url) =>
                  const Center(child: CircularProgressIndicator()),
              errorWidget: (context, url, error) => const Icon(Icons.error),
            ))
          : Text(
              contact.name![0].toUpperCase(),
              style: const TextStyle(color: Colors.white),
            ),
    );
  }
}
