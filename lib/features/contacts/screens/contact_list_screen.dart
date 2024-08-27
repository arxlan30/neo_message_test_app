import 'package:flutter/material.dart';
import 'package:neo_messaging_app/features/contacts/forms/contact_form.dart';
import 'package:neo_messaging_app/features/contacts/screens/contact_detail_screen.dart';
import 'package:neo_messaging_app/features/contacts/screens/contact_search_screen.dart';
import 'package:neo_messaging_app/features/contacts/widgets/contact_profile_picture.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_database.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/widgets/loading_screen.dart';

class ContactListScreen extends StatelessWidget {
  const ContactListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Provider.of<ContactDatabase>(context).deleteDatabase();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () async {
              context.read(ProviderService.keyboardProvider).isKeyboardVisible =
                  false;
              context.read(ProviderService.keyboardProvider).setState();
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ContactSearchScreen(),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: StreamBuilder<List<Contact>>(
          stream: context
              .read(ProviderService.contactDatabaseProvider)
              .watchAllContacts(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingScreen(loadingText: 'Loading contacts...');
            } else if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(child: Text('No contacts available'));
            }

            final contacts = snapshot.data!;
            final groupedContacts = _groupContacts(contacts);
            final sortedKeys = groupedContacts.keys.toList()..sort();
            sortedKeys.remove('*');
            sortedKeys.insert(0, '*');
            if (groupedContacts.containsKey('#')) {
              sortedKeys.remove('#');
              sortedKeys.add('#');
            }

            return ListView.builder(
              itemCount: sortedKeys.length,
              itemBuilder: (context, index) {
                final initial = sortedKeys[index];
                final contactsForInitial = groupedContacts[initial]!;

                if (contactsForInitial.isEmpty) {
                  return const SizedBox.shrink();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 30,
                          child: Center(
                            child: initial == '*'
                                ? const Icon(
                                    Icons.star,
                                    size: 20,
                                  )
                                : Text(
                                    initial,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                        Expanded(
                          child: _buildContactWidget(
                            context,
                            contactsForInitial[0],
                          ),
                        ),
                      ],
                    ),
                    ...contactsForInitial.skip(1).map(
                          (contact) => Row(
                            children: [
                              const SizedBox(width: 30),
                              Expanded(
                                child: _buildContactWidget(context, contact),
                              ),
                            ],
                          ),
                        ),
                  ],
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        shape: const CircleBorder(),
        onPressed: () {
          context.read(ProviderService.keyboardProvider).isKeyboardVisible =
              false;
          context.read(ProviderService.keyboardProvider).setState();

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ContactForm(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  /// Groups and returns contacts by their favourite status/initials.
  Map<String, List<Contact>> _groupContacts(List<Contact> contacts) {
    final Map<String, List<Contact>> groupedContacts = {'*': []};

    for (Contact contact in contacts) {
      // Group favourite contacts.
      if (contact.isFavourite == 1) {
        groupedContacts['*']!.add(contact);
        continue;
      }

      // Group contacts with non-Latin-alphabetic initial.
      String initial = contact.firstName[0].toUpperCase();
      if (!RegExp(r'[A-Z]').hasMatch(initial)) {
        initial = '#';
      }

      // Create the list of contacts with the current initial if
      // it does not exist.
      if (!groupedContacts.containsKey(initial)) {
        groupedContacts[initial] = [];
      }
      groupedContacts[initial]!.add(contact);
    }

    return groupedContacts;
  }

  /// Widget to display full name and profile picture of a [Contact].
  Widget _buildContactWidget(BuildContext context, Contact contact) {
    return Padding(
      padding: const EdgeInsets.all(2.0),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15.0),
        ),
        leading: ContactProfilePicture(contact: contact),
        title: RichText(
          text: TextSpan(
            style: DefaultTextStyle.of(context).style,
            children: [
              TextSpan(text: contact.firstName),
              if (contact.middleName.isNotEmpty) const TextSpan(text: ' '),
              TextSpan(text: contact.middleName),
              if (contact.lastName.isNotEmpty) const TextSpan(text: ' '),
              TextSpan(text: contact.lastName)
            ],
          ),
        ),
        onTap: () async {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ContactDetailScreen(contact: contact),
            ),
          );
        },
      ),
    );
  }
}
