// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:neo_messaging_app/features/contacts/screens/contact_detail_screen.dart';
// import 'package:neo_messaging_app/features/contacts/widgets/contact_profile_picture.dart';
// // import 'package:neo_messaging_app/features/keyboard/virtual_keyboard_custom_layout_onex.dart';
// import 'package:neo_messaging_app/services/state_service.dart';
// import '../../../models/contact_model/contact_history.dart';
// import '../../../models/contact_model/database/contact_database.dart';
// import '../../../services/provider_service.dart';
//
// /// Screen to search for [Contact]s within the list.
// /// If search query is empty then shows accessed [Contact]s, sorted by
// /// most recent using the corresponding entry in [ContactHistory.dateAccessed].
// class ContactSearchScreen extends StatefulWidget {
//   const ContactSearchScreen({super.key});
//
//   @override
//   State<ContactSearchScreen> createState() => _ContactSearchScreenState();
// }
//
// class _ContactSearchScreenState extends State<ContactSearchScreen> {
//   final _searchFocusNode = FocusNode();
//
//   final TextEditingController _searchController =
//       TextEditingController(text: '');
//
//   String _searchQuery = '';
//
//   @override
//   Widget build(BuildContext context) {
//     return Consumer(builder: (context, ref, child) {
//       final viewModel = ref.watch(ProviderService.keyboardProvider);
//
//       return GestureDetector(
//         onTap: () {
//           FocusScope.of(context).unfocus();
//           viewModel.isKeyboardVisible = false;
//           viewModel.setState();
//         },
//         child: Scaffold(
//           appBar: AppBar(
//             title: TextFormField(
//               focusNode: _searchFocusNode,
//               decoration: const InputDecoration(
//                 hintText: 'Search contacts...',
//                 border: InputBorder.none,
//               ),
//               controller: _searchController,
//               keyboardType: TextInputType.none,
//               onTap: () {
//                 viewModel.isKeyboardVisible = true;
//                 viewModel.controllerKeyboard = _searchController;
//                 viewModel.setState();
//               },
//             ),
//           ),
//           body: Stack(
//             children: [
//               Padding(
//                 padding: const EdgeInsets.all(8.0),
//                 child: StreamBuilder<List<Contact>>(
//                   stream: context
//                       .read(ProviderService.contactDatabaseProvider)
//                       .watchAllContacts(),
//                   builder: (context, snapshot) {
//                     if (snapshot.hasError) {
//                       return Center(child: Text('Error: ${snapshot.error}'));
//                     } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
//                       return const Center(child: Text('No contacts available'));
//                     }
//
//                     // Sort contacts based on access date, most recent first.
//                     final contacts = snapshot.data!;
//                     final contactHistory = context
//                         .read(ProviderService.contactHistoryServiceProvider)
//                         .history;
//                     _sortContactsByAccessDate(contacts, contactHistory);
//                     final filteredContacts =
//                         _filterContacts(contacts, contactHistory);
//
//                     return ListView.builder(
//                       itemCount: filteredContacts.length,
//                       itemBuilder: (context, index) {
//                         final contact = filteredContacts[index];
//
//                         return _buildContactWidget(context, contact);
//                       },
//                     );
//                   },
//                 ),
//               ),
//               // if (viewModel.isKeyboardVisible)
//               //   Align(
//               //     alignment: Alignment.bottomCenter,
//               //     child: SizedBox(
//               //       height: 182,
//               //       child: KeyboardAux(
//               //         languageChangeCallback: () {
//               //           viewModel.showSelectionDialog();
//               //         },
//               //         focus: _searchFocusNode,
//               //         onKeyPressFunction: () {
//               //           setState(() {
//               //             _searchQuery = _searchController.text;
//               //           });
//               //         },
//               //         controller: viewModel.controllerKeyboard,
//               //         typeLayout: viewModel.typeLayout,
//               //         keyboardLanguage: viewModel.userLanguage,
//               //       ),
//               //     ),
//               //   ),
//             ],
//           ),
//           bottomNavigationBar: viewModel.isKeyboardVisible
//               ? const SizedBox()
//               : context
//                           .read(ProviderService.contactHistoryServiceProvider)
//                           .history
//                           .isNotEmpty &&
//                       _searchQuery.isEmpty
//                   ? Padding(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 16, vertical: 8),
//                       child: TextButton(
//                         onPressed: () async {
//                           await context
//                               .read(
//                                   ProviderService.contactHistoryServiceProvider)
//                               .clearSearchHistory();
//                         },
//                         child: const Text(
//                           'Clear recent history',
//                           style: TextStyle(fontStyle: FontStyle.italic),
//                         ),
//                       ),
//                     )
//                   : const SizedBox.shrink(),
//         ),
//       );
//     });
//   }
//
//   // Filters contacts based on current search query.
//   List<Contact> _filterContacts(
//       List<Contact> contacts, List<ContactHistory> contactHistory) {
//     if (_searchQuery.trim().isEmpty) {
//       final historyIds = contactHistory.map((history) => history.id).toList();
//       return contacts
//           .where((contact) => historyIds.contains(contact.id))
//           .toList();
//     }
//
//     // Check if query matches name/company/emails/phones.
//     return contacts.where((Contact contact) {
//       final query = _searchQuery.toLowerCase().trim();
//       return contact.firstName.toLowerCase().contains(query) ||
//           (contact.lastName.toLowerCase().contains(query)) ||
//           (contact.middleName.toLowerCase().contains(query)) ||
//           (contact.company.toLowerCase().contains(query)) ||
//           contact.emails
//               .any((email) => email.address.toLowerCase().contains(query)) ||
//           contact.phones
//               .any((phone) => phone.number.toLowerCase().contains(query));
//     }).toList();
//   }
//
//   // Bolds texts in contact search results that match search query.
//   TextSpan _highlightText(String text, String query) {
//     if (query.isEmpty) return TextSpan(text: text);
//
//     final matches = query.toLowerCase().trim();
//     final textLower = text.toLowerCase();
//     final spans = <TextSpan>[];
//     int start = 0;
//
//     while (start < text.length) {
//       final startIndex = textLower.indexOf(matches, start);
//       if (startIndex == -1) {
//         spans.add(TextSpan(text: text.substring(start)));
//         break;
//       }
//       if (startIndex > start) {
//         spans.add(TextSpan(text: text.substring(start, startIndex)));
//       }
//       final endIndex = startIndex + matches.length;
//       spans.add(
//         TextSpan(
//           text: text.substring(startIndex, endIndex),
//           style: const TextStyle(fontWeight: FontWeight.bold),
//         ),
//       );
//       start = endIndex;
//     }
//
//     return TextSpan(children: spans);
//   }
//
//   // Builds a widget to display brief contact info.
//   ListTile _buildContactWidget(BuildContext context, Contact contact) {
//     return ListTile(
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(15.0),
//       ),
//       leading: ContactProfilePicture(contact: contact),
//       title: RichText(
//         text: TextSpan(
//           style: DefaultTextStyle.of(context).style,
//           children: [
//             _highlightText(contact.firstName, _searchQuery),
//             if (contact.middleName.isNotEmpty) const TextSpan(text: ' '),
//             _highlightText(contact.middleName, _searchQuery),
//             if (contact.lastName.isNotEmpty) const TextSpan(text: ' '),
//             _highlightText(contact.lastName, _searchQuery),
//           ],
//         ),
//       ),
//       subtitle: _buildSubtitle(contact),
//       onTap: () {
//         // Navigate to the contact's detailed view.
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (context) => ContactDetailScreen(contact: contact),
//           ),
//         );
//       },
//     );
//   }
//
//   // Builds the subtitle of the given contact in search results.
//   Widget _buildSubtitle(Contact contact) {
//     if (_searchQuery.isNotEmpty) {
//       if (contact.company.toLowerCase().contains(_searchQuery.toLowerCase())) {
//         return RichText(
//           text: TextSpan(
//             style: const TextStyle(color: Colors.black54),
//             children: [
//               _highlightText('Company: ${contact.company}', _searchQuery)
//             ],
//           ),
//         );
//       } else if (contact.emails.any((email) =>
//           email.address.toLowerCase().contains(_searchQuery.toLowerCase()))) {
//         final email = contact.emails.firstWhere((email) =>
//             email.address.toLowerCase().contains(_searchQuery.toLowerCase()));
//         return RichText(
//           text: TextSpan(
//             style: const TextStyle(color: Colors.black54),
//             children: [_highlightText('Email: ${email.address}', _searchQuery)],
//           ),
//         );
//       } else if (contact.phones.any((phone) =>
//           phone.number.toLowerCase().contains(_searchQuery.toLowerCase()))) {
//         final phone = contact.phones.firstWhere((phone) =>
//             phone.number.toLowerCase().contains(_searchQuery.toLowerCase()));
//         return RichText(
//           text: TextSpan(
//             style: const TextStyle(color: Colors.black54),
//             children: [_highlightText('Phone: ${phone.number}', _searchQuery)],
//           ),
//         );
//       }
//     }
//     return const SizedBox.shrink();
//   }
//
//   void _sortContactsByAccessDate(
//       List<Contact> contacts, List<ContactHistory> contactHistory) {
//     // Create a lookup map for quick access to dateAccessed by contact id.
//     final Map<int, int> accessDateMap = {
//       for (var history in contactHistory) history.id: history.dateAccessed
//     };
//
//     // Sort the contacts based on the dateAccessed, most recent first.
//     contacts.sort((a, b) {
//       final dateA = accessDateMap[a.id] ?? 0;
//       final dateB = accessDateMap[b.id] ?? 0;
//       return dateB.compareTo(dateA); // Sort in descending order.
//     });
//   }
// }
