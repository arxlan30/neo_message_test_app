import 'dart:math';
import 'package:flutter/material.dart';
import 'package:neo_messaging_app/features/chat_app_ui/chat_main_page.dart';
import 'package:neo_messaging_app/features/contacts/forms/contact_form.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_database.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_email.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_info.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_phone.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/widgets/error_screen.dart';
import 'package:neo_messaging_app/widgets/loading_screen.dart';
import 'package:neo_messaging_app/widgets/snackbar.dart';


/// Screen to displays details of a [Contact].
class ContactDetailScreen extends StatelessWidget {
  final Contact contact;

  const ContactDetailScreen({super.key, required this.contact});

  @override
  Widget build(BuildContext context) {
    // Provider.of<ContactHistoryService>(context, listen: false)
    //     .saveToSearchHistory(contact.id!);
    context
        .read(ProviderService.contactHistoryServiceProvider)
        .saveToSearchHistory(contact.id!);

    final service = context.read(ProviderService.contactDatabaseProvider);

    return StreamBuilder<Contact?>(
      stream: service.watchContactById(contact.id!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen(loadingText: 'Loading contact info');
        } else if (snapshot.hasError) {
          return ErrorScreen(error: '${snapshot.error}');
        } else if (!snapshot.hasData) {
          return const ErrorScreen(error: 'Could not load contact info');
        }

        final watchedContact = snapshot.data ?? contact;
        final phones = watchedContact.phones;
        final emails = watchedContact.emails;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Contact details'),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () {
                  // Navigate to the contact form
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ContactForm(contact: watchedContact),
                    ),
                  );
                },
              ),
              watchedContact.isFavourite == 0
                  ? IconButton(
                      icon: const Icon(Icons.star_border),
                      onPressed: () {
                        // Set contact as favourite.
                        service.updateFavoriteStatus(watchedContact.id!, 1);
                        showSnackBar(context, 'Contact added to favourites');
                      },
                    )
                  : IconButton(
                      icon: const Icon(Icons.star),
                      onPressed: () {
                        // Remove contact from favourite.
                        service.updateFavoriteStatus(watchedContact.id!, 0);
                        showSnackBar(
                            context, 'Contact removed from favourites');
                      },
                    ),
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () async {
                  await showDialog<bool>(
                    context: context,
                    builder: (BuildContext context) => AlertDialog(
                      title: const Text('Delete contact'),
                      content: const Text('Deletion cannot be reversed.'),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () async {
                            Navigator.pop(context, true);
                            await service.deleteContact(watchedContact.id!);
                            if (context.mounted) {
                              Navigator.pop(context);
                              showSnackBar(context, 'Contact deleted');
                            }
                          },
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(8.0),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    alignment: Alignment.center,
                    child: CircleAvatar(
                      radius: min(MediaQuery.of(context).size.width,
                              MediaQuery.of(context).size.height) *
                          0.10,
                      backgroundColor: Colors.primaries[
                          watchedContact.id! % Colors.primaries.length],
                      child: watchedContact.profilePicture.isNotEmpty
                          ? ClipOval(
                              child: Image.network(
                                watchedContact.profilePicture,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              ),
                            )
                          : Text(
                              watchedContact.firstName[0].toUpperCase(),
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineLarge
                                  ?.copyWith(color: Colors.white),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  RichText(
                    text: TextSpan(
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                      children: [
                        TextSpan(text: watchedContact.firstName),
                        if (watchedContact.middleName.isNotEmpty)
                          const TextSpan(text: ' '),
                        TextSpan(text: watchedContact.middleName),
                        if (watchedContact.lastName.isNotEmpty)
                          const TextSpan(text: ' '),
                        TextSpan(text: watchedContact.lastName)
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.email),
                        onPressed: emails.isEmpty
                            ? null
                            : () {
                                // Handle email action
                              },
                      ),
                      IconButton(
                        icon: const Icon(Icons.message),
                        onPressed: () {
                          // Navigator.push(
                          //   context,
                          //   MaterialPageRoute(
                          //     builder: (context) => const ChatPage(),
                          //   ),
                          // );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.phone),
                        onPressed: phones.isEmpty
                            ? null
                            : () {
                                // Handle phone call action
                              },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildSectionWidget(
                    _buildPriorityContactSection(
                      context,
                      watchedContact,
                      'Primary',
                      watchedContact.primaryContact,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildSectionWidget(
                    _buildPriorityContactSection(
                      context,
                      watchedContact,
                      'Secondary',
                      watchedContact.secondaryContact,
                    ),
                  ),
                  // const SizedBox(height: 8),
                  // _buildSectionWidget(
                  //   _buildPriorityContactSection(
                  //     context,
                  //     watchedContact,
                  //     'Alternative',
                  //     watchedContact.alternativeContact,
                  //   ),
                  // ),
                  const SizedBox(height: 8),
                  if (phones.isNotEmpty || emails.isNotEmpty)
                    _buildSectionWidget(
                      _buildOtherContactInfoSection(watchedContact),
                    ),
                  const SizedBox(height: 8),
                  if (watchedContact.company.isNotEmpty)
                    _buildSectionWidget(
                      _buildAboutSection(watchedContact),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Decorated container to wrap each info section.
  Widget _buildSectionWidget(Widget sectionWidget) {
    return Container(
      decoration: BoxDecoration(
        color: const Color.fromARGB(96, 156, 154, 154).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: sectionWidget,
    );
  }

  /// Displays [Contact.primaryContact], [Contact.secondaryContact], and
  /// [Contact.alternativeContact].
  Widget _buildPriorityContactSection(
    BuildContext context,
    Contact contact,
    String title,
    ContactInfo? contactInfo,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(title),
        _buildInfoTile(context, contact, contactInfo),
      ],
    );
  }

  /// Displays the details of a given [ContactInfo].
  ListTile _buildInfoTile(
      BuildContext context, Contact contact, ContactInfo? contactInfo) {
    if (contactInfo != null) {
      switch (contactInfo.type) {
        case ContactInfoType.phone:
          return _buildPhoneTile(
              contactInfo.value as Phone, const Icon(Icons.phone));
        case ContactInfoType.email:
          return _buildEmailTile(
              contactInfo.value as Email, const Icon(Icons.email));
      }
    } else {
      return ListTile(
        leading: const Icon(Icons.add),
        title: const Text('Add'),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ContactForm(contact: contact),
            ),
          );
        },
      );
    }
  }

  /// Widget to display a [Phone]'s info.
  ListTile _buildPhoneTile(Phone phone, Icon? icon) {
    return ListTile(
      leading: icon ?? const SizedBox.shrink(),
      // title: Text(
      //   '${phone.countryCode != null ? '(+${phone.countryCode}) ' : ''}${phone.number}',
      // ),
      title: Text(phone.number),
      subtitle: phone.label!.isNotEmpty ? Text(phone.label!) : null,
    );
  }

  /// Widget to display an [Email]'s info.
  ListTile _buildEmailTile(Email email, Icon? icon) {
    return ListTile(
      leading: icon ?? const SizedBox.shrink(),
      title: Text(
        email.address,
      ),
      subtitle: email.label!.isNotEmpty ? Text(email.label!) : null,
    );
  }

  /// Displays all other contact information.
  Widget _buildOtherContactInfoSection(Contact contact) {
    final phones = contact.phones;
    final emails = contact.emails;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Other contact info'),
        ...List.generate(
            phones.length,
            (int index) => _buildPhoneTile(
                phones[index], index == 0 ? const Icon(Icons.phone) : null)),
        ...List.generate(
            emails.length,
            (int index) => _buildEmailTile(
                emails[index], index == 0 ? const Icon(Icons.email) : null)),
      ],
    );
  }

  /// Displays non-contact information of a [Contact] e.g [Contact.company].
  Widget _buildAboutSection(Contact contact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('About'),
        ListTile(
          leading: const Icon(Icons.business),
          title: Text(contact.company),
        ),
      ],
    );
  }

  /// Builds the header of an info section.
  Padding _buildSectionHeader(String headerText) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 8),
      child: Text(
        headerText,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}
