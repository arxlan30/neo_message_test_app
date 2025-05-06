import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neo_messaging_app/constants/app_colors.dart';
import 'package:neo_messaging_app/features/contacts/forms/contact_form.dart';
import 'package:neo_messaging_app/features/contacts/widgets/contact_profile_picture.dart';

import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';

import '../../../models/chat_models/chat_model.dart';
import '../../../models/user_model.dart';
import '../../chat_app_ui/chat_main_page.dart';

class ContactListScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(ProviderService.contactsProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Contacts',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.black),
        ),
      ),
      body: Padding(
          padding: const EdgeInsets.all(8.0),
          child: FutureBuilder<List<User>>(
            future: viewModel.getContacts(), // async call
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text('No contacts found'));
              }

              final contacts = snapshot.data!;
              final groupedContacts = _groupContacts(contacts);
              final sortedKeys = groupedContacts.keys.toList()..sort();

              // Move '*' to the top, '#' to the bottom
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
                                  ? const Icon(Icons.star, size: 20)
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
          )
          //   },
          // ),
          ),
      // floatingActionButton: FloatingActionButton(
      //   shape: const CircleBorder(),
      //   onPressed: () {
      //     context.read(ProviderService.keyboardProvider).isKeyboardVisible =
      //         false;
      //     context.read(ProviderService.keyboardProvider).setState();
      //
      //     Navigator.push(
      //       context,
      //       MaterialPageRoute(
      //         builder: (context) => const ContactForm(),
      //       ),
      //     );
      //   },
      //   child: const Icon(Icons.add),
      // ),
    );
  }

  /// Groups and returns contacts by their favourite status/initials.
  Map<String, List<User>> _groupContacts(List<User> contacts) {
    final Map<String, List<User>> groupedContacts = {'*': []};

    for (User contact in contacts) {
      // Group favourite contacts.
      // if (contact.isFavourite == 1) {
      //   groupedContacts['*']!.add(contact);
      //   continue;
      // }

      // Group contacts with non-Latin-alphabetic initial.
      String initial = contact.name![0].toUpperCase();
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
  Widget _buildContactWidget(BuildContext context, User contact) {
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
              TextSpan(text: contact.name),
            ],
          ),
        ),
        onTap: () async {
          // final messages = await ref
          //     .read(ProviderService.chatProvider)
          //     .getChats(widget.chatUsers.chatId);

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatPage(
                chatUsers: ChatModel(
                    chatId: '',
                    participants: [
                      ChatParticipant(
                          id: StateService.currentUser!.userId!,
                          name: StateService.currentUser!.name!,
                          image: StateService.currentUser!.image!),
                      ChatParticipant(
                          id: contact.userId!,
                          name: contact.name!,
                          image: contact.image!)
                    ],
                    participantIds: [],
                    lastMessage: '',
                    lastMessageTimestamp: Timestamp.now(),
                    unreadCount: {}),
              ),
            ),
          );
        },
      ),
    );
  }
}
