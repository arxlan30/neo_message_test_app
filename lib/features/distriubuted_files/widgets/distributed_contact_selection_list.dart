import 'package:flutter/material.dart';
import 'package:neo_messaging_app/constants/app_colors.dart';
import 'package:neo_messaging_app/features/contacts/widgets/contact_profile_picture.dart';
import 'package:neo_messaging_app/models/user_model.dart';

class DistributedContactSelectionList extends StatelessWidget {
  final Future<List<User>> contactsFuture;
  final Set<String> selectedContactIds;
  final bool isSelectionLocked;
  final ValueChanged<String> onToggleContact;

  const DistributedContactSelectionList({
    super.key,
    required this.contactsFuture,
    required this.selectedContactIds,
    required this.isSelectionLocked,
    required this.onToggleContact,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<User>>(
      future: contactsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error loading contacts: ${snapshot.error}',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red.shade700),
            ),
          );
        }

        final contacts = snapshot.data ?? [];
        if (contacts.isEmpty) {
          return const Center(child: Text('No contacts found'));
        }

        final groupedContacts = _groupContacts(contacts);
        final sortedKeys = groupedContacts.keys.toList()..sort();

        // Put '#' at the end.
        sortedKeys.remove('#');
        if (groupedContacts.containsKey('#')) {
          sortedKeys.add('#');
        }

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 12),
          itemCount: sortedKeys.length,
          itemBuilder: (context, index) {
            final initial = sortedKeys[index];
            final contactsForInitial = groupedContacts[initial] ?? [];

            if (contactsForInitial.isEmpty) return const SizedBox.shrink();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                for (final contact in contactsForInitial) _buildContactRow(context, contact),
                const SizedBox(height: 8),
              ],
            );
          },
        );
      },
    );
  }

  Map<String, List<User>> _groupContacts(List<User> contacts) {
    final Map<String, List<User>> groupedContacts = {};

    for (final contact in contacts) {
      final name = (contact.name ?? '').trim();
      final hasName = name.isNotEmpty;
      final initialCandidate = hasName ? name[0].toUpperCase() : '#';
      final initial = RegExp(r'[A-Z]').hasMatch(initialCandidate) ? initialCandidate : '#';
      groupedContacts.putIfAbsent(initial, () => []);
      groupedContacts[initial]!.add(contact);
    }

    return groupedContacts;
  }

  Widget _buildContactRow(BuildContext context, User contact) {
    final contactId = contact.userId ?? '';
    final name = (contact.name ?? '').trim();

    if (contactId.isEmpty) {
      // Fallback: show without selection.
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: ListTile(
          leading: contact.name != null && contact.name!.isNotEmpty
              ? ContactProfilePicture(contact: contact)
              : const CircleAvatar(child: Icon(Icons.person)),
          title: Text(name.isEmpty ? 'Unknown' : name),
        ),
      );
    }

    final isSelected = selectedContactIds.contains(contactId);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: Opacity(
        opacity: isSelectionLocked ? 0.55 : 1,
        child: ListTile(
          onTap: isSelectionLocked
              ? null
              : () {
                  onToggleContact(contactId);
                },
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          leading: ContactProfilePicture(contact: contact),
          title: Text(
            name.isEmpty ? 'Unknown' : name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: Checkbox(
            value: isSelected,
            onChanged: isSelectionLocked
                ? null
                : (_) => onToggleContact(contactId),
            activeColor: AppColors.blueShade3,
          ),
        ),
      ),
    );
  }
}

