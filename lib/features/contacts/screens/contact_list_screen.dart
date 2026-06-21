import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:neo_messaging_app/constants/app_colors.dart';
import 'package:neo_messaging_app/features/chat_app_ui/chat_main_page.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/widgets/neo_compact_refresh.dart';

import '../../../models/chat_models/chat_model.dart';
import '../../../models/user_model.dart';
import '../../contacts/widgets/contact_profile_picture.dart';

class ContactListScreen extends ConsumerStatefulWidget {
  const ContactListScreen({super.key});

  @override
  ConsumerState<ContactListScreen> createState() => _ContactListScreenState();
}

class _ContactListScreenState extends ConsumerState<ContactListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = ref.read(ProviderService.contactsProvider);
      if (!vm.loadedOnce) vm.loadContacts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = ref.watch(ProviderService.contactsProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 44,
        title: const Text(
          'Contacts',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.black,
            fontSize: 15,
          ),
        ),
        actions: [
          NeoRefreshButton(
            loading: viewModel.loading,
            onPressed: () => viewModel.refreshContacts(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: viewModel.loading && !viewModel.loadedOnce
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : viewModel.contacts.isEmpty
              ? Center(
                  child: Text(
                    viewModel.loadedOnce ? 'No contacts found' : 'Tap refresh',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _ContactListBody(contacts: viewModel.contacts),
                ),
    );
  }
}

class _ContactListBody extends StatelessWidget {
  const _ContactListBody({required this.contacts});

  final List<User> contacts;

  @override
  Widget build(BuildContext context) {
    final grouped = _groupContacts(contacts);
    final sortedKeys = grouped.keys.toList()..sort();
    sortedKeys.remove('*');
    sortedKeys.insert(0, '*');
    if (grouped.containsKey('#')) {
      sortedKeys.remove('#');
      sortedKeys.add('#');
    }

    return ListView.builder(
      itemCount: sortedKeys.length,
      itemBuilder: (context, index) {
        final initial = sortedKeys[index];
        final group = grouped[initial]!;
        if (group.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 4, bottom: 2),
              child: initial == '*'
                  ? const Icon(Icons.star, size: 16)
                  : Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
            ...group.map((c) => _ContactTile(contact: c)),
          ],
        );
      },
    );
  }

  Map<String, List<User>> _groupContacts(List<User> contacts) {
    final grouped = <String, List<User>>{'*': []};
    for (final contact in contacts) {
      final name = (contact.name ?? '').trim();
      if (name.isEmpty) {
        grouped.putIfAbsent('#', () => []).add(contact);
        continue;
      }
      var initial = name[0].toUpperCase();
      if (!RegExp(r'[A-Z]').hasMatch(initial)) initial = '#';
      grouped.putIfAbsent(initial, () => []).add(contact);
    }
    return grouped;
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({required this.contact});

  final User contact;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
      leading: SizedBox(
        width: 36,
        height: 36,
        child: ContactProfilePicture(contact: contact),
      ),
      title: Text(
        contact.name ?? '',
        style: const TextStyle(fontSize: 14),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatPage(
              chatUsers: ChatModel(
                chatId: '',
                participants: [
                  ChatParticipant(
                    id: StateService.currentUser!.userId!,
                    name: StateService.currentUser!.name!,
                    image: StateService.currentUser!.image!,
                  ),
                  ChatParticipant(
                    id: contact.userId!,
                    name: contact.name!,
                    image: contact.image ?? '',
                  ),
                ],
                participantIds: [],
                lastMessage: '',
                lastMessageTimestamp: Timestamp.now(),
                unreadCount: {},
              ),
            ),
          ),
        );
      },
    );
  }
}
