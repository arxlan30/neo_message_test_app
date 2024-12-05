import "package:drift/drift.dart" as drift;
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:neo_messaging_app/features/contacts/utils/contact_utils.dart";
// import "package:neo_messaging_app/features/keyboard/virtual_keyboard_custom_layout_onex.dart";
import "package:neo_messaging_app/models/contact_model/database/contact_database.dart";
import "package:neo_messaging_app/models/contact_model/database/contact_email.dart";
import "package:neo_messaging_app/models/contact_model/database/contact_info.dart";
import "package:neo_messaging_app/models/contact_model/database/contact_phone.dart";
import "package:neo_messaging_app/services/provider_service.dart";
import "package:neo_messaging_app/services/state_service.dart";
import "package:neo_messaging_app/utils/validators.dart";
import "package:neo_messaging_app/widgets/snackbar.dart";

/// The form to add/update a [Contact].
class ContactForm extends StatefulWidget {
  final Contact? contact;

  const ContactForm({super.key, this.contact});

  @override
  State<ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<ContactForm> {
  // Create a global key that uniquely identifies the Form widget
  // and allows validation of the form.
  final _formKey = GlobalKey<FormState>();

  // Controllers for the text fields
  final TextEditingController _firstNameController =
      TextEditingController(text: '');

  final TextEditingController _lastNameController =
      TextEditingController(text: '');

  final TextEditingController _middleNameController =
      TextEditingController(text: '');

  final TextEditingController _companyController =
      TextEditingController(text: '');
  final TextEditingController _contactController1 =
      TextEditingController(text: '');
  final TextEditingController _contactController2 =
      TextEditingController(text: '');

  ContactInfo? _primaryContact;

  ContactInfo? _secondaryContact;

  ContactInfo? _alternativeContact;

  String _profilePicture = '';

  int _isFavourite = 0;

  List<Phone> _phones = [];

  List<Email> _emails = [];

  /// Holds controllers and focusNodes for phone/emails + their label fields.
  final List<TextEditingController> _phoneControllers = [];
  final List<FocusNode> _phoneFocusNodes = [];
  final List<TextEditingController> _phoneLabelControllers = [];
  final List<FocusNode> _phoneLabelFocusNodes = [];

  final List<TextEditingController> _emailControllers = [];
  final List<FocusNode> _emailFocusNodes = [];
  final List<TextEditingController> _emailLabelControllers = [];
  final List<FocusNode> _emailLabelFocusNodes = [];

  /// Initial [Contact] data to detect unsaved changes.
  Contact? _initialContact;

  @override
  void initState() {
    super.initState();

    if (widget.contact != null) {
      _initialContact = widget.contact!;
      _firstNameController.text = _initialContact!.firstName;
      _lastNameController.text = _initialContact!.lastName;
      _middleNameController.text = _initialContact!.middleName;
      _companyController.text = _initialContact!.company;
      _primaryContact = _initialContact!.primaryContact;

      if (_primaryContact != null) {
        // assigning value to primary and secondary contact
        if (_primaryContact!.type == ContactInfoType.phone) {
          _contactController1.text = (_primaryContact?.value as Phone).number;
        } else {
          _contactController1.text = (_primaryContact?.value as Email).address;
        }
      }
      _secondaryContact = _initialContact!.secondaryContact;
      if (_secondaryContact != null) {
        if (_secondaryContact!.type == ContactInfoType.phone) {
          _contactController2.text = (_secondaryContact?.value as Phone).number;
        } else {
          _contactController2.text =
              (_secondaryContact?.value as Email).address;
        }
      }
      _alternativeContact = _initialContact!.alternativeContact;
      _phones = List.from(_initialContact!.phones);
      _emails = List.from(_initialContact!.emails);
      _profilePicture = _initialContact!.profilePicture;
      _isFavourite = _initialContact!.isFavourite;
    } else {
      _initialContact = _contactFromFormData();
    }
  }

  bool _isUnchanged() =>
      (contactEquals(_initialContact, _contactFromFormData()));
  FocusNode focusNode1 = FocusNode();
  FocusNode focusNode2 = FocusNode();
  FocusNode focusNode3 = FocusNode();
  FocusNode focusNode4 = FocusNode();
  FocusNode focusNode5 = FocusNode();
  FocusNode focusNode6 = FocusNode();
  FocusNode focus = FocusNode();

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final viewModel = ref.watch(ProviderService.keyboardProvider);

      return GestureDetector(
        onTap: () {
          FocusScope.of(context).unfocus();
          viewModel.isKeyboardVisible = false;
          viewModel.setState();
        },
        child: Scaffold(
            appBar: AppBar(
              title: widget.contact != null
                  ? const Text('Update contact')
                  : const Text('New contact'),
              actions: [
                IconButton(
                    icon: const Icon(Icons.save),
                    onPressed: () {
                      viewModel.isKeyboardVisible = false;
                      viewModel.setState();
                      _onSubmit(context);
                    }),
              ],
            ),
            body: Stack(
              children: [
                SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Form(
                      // Handles this screen's pop logic.
                      canPop: false,
                      onPopInvokedWithResult:
                          (bool didPop, Object? result) async {
                        viewModel.isKeyboardVisible = false;
                        viewModel.setState();
                        if (didPop) {
                          return;
                        }
                        final bool shouldPop = await _onPop();
                        if (shouldPop && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                      key: _formKey,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),

                          // First name field.
                          TextFormField(
                            controller: _firstNameController,
                            focusNode: focusNode1,
                            onTap: () {
                              focus = focusNode1;

                              viewModel.isKeyboardVisible = true;
                              viewModel.controllerKeyboard =
                                  _firstNameController;
                              viewModel.setState();
                            },
                            decoration:
                                const InputDecoration(labelText: 'First Name'),
                            validator: (value) => value!.isEmpty
                                ? 'First name is required'
                                : null,
                          ),
                          const SizedBox(height: 8),

                          // Middle name field.
                          TextFormField(
                            controller: _middleNameController,
                            focusNode: focusNode2,
                            onTap: () {
                              focus = focusNode2;

                              viewModel.isKeyboardVisible = true;
                              viewModel.controllerKeyboard =
                                  _middleNameController;
                              viewModel.setState();
                            },
                            decoration:
                                const InputDecoration(labelText: 'Middle Name'),
                          ),
                          const SizedBox(height: 8),

                          // Last name field.
                          TextFormField(
                            controller: _lastNameController,
                            maxLines: 1,
                            decoration:
                                const InputDecoration(labelText: 'Last Name'),
                            focusNode: focusNode3,
                            onTap: () {
                              focus = focusNode3;

                              viewModel.isKeyboardVisible = true;
                              viewModel.controllerKeyboard =
                                  _lastNameController;
                              viewModel.setState();
                            },
                          ),
                          const SizedBox(height: 8),

                          // Company name field.
                          TextFormField(
                            controller: _companyController,
                            decoration:
                                const InputDecoration(labelText: 'Company'),
                            focusNode: focusNode4,
                            onTap: () {
                              focus = focusNode4;
                              viewModel.isKeyboardVisible = true;
                              viewModel.controllerKeyboard = _companyController;
                              viewModel.setState();
                            },
                          ),
                          const SizedBox(height: 8),

                          // Primary contact field.
                          _buildPriorityContactInfoField(
                            'Primary contact method',
                            _primaryContact,
                            _contactController1,
                            focusNode5,
                            (value) => setState(() => _primaryContact = value),
                          ),
                          const SizedBox(height: 8),

                          // Secondary contact field.
                          _buildPriorityContactInfoField(
                            'Secondary contact method',
                            _secondaryContact,
                            _contactController2,
                            focusNode6,
                            (value) =>
                                setState(() => _secondaryContact = value),
                          ),
                          const SizedBox(height: 8),

                          // Alternative contact field.
                          // _buildPriorityContactInfoField(
                          //   'Alternative contact method',
                          //   _alternativeContact,
                          //   (value) =>
                          //       setState(() => _alternativeContact = value),
                          // ),
                          // const SizedBox(height: 8),
                          //
                          // // Other contact fields.
                          // Text('Other contact method',
                          //     style: Theme.of(context).textTheme.titleSmall),
                          // const SizedBox(height: 8),
                          // _buildPhoneFields(),
                          // const SizedBox(height: 8),
                          // _buildEmailFields(),
                          // const SizedBox(height: 8),

                          // Submit button.
                          Center(child: _buildSubmitButton()),
                          SizedBox(
                              height: viewModel.isKeyboardVisible ? 182 : 8),
                        ],
                      ),
                    ),
                  ),
                ),
                // if (viewModel.isKeyboardVisible)
                //   Align(
                //     alignment: Alignment.bottomCenter,
                //     child: SizedBox(
                //       height: 182,
                //       child: KeyboardAux(
                //         languageChangeCallback: () {
                //           viewModel.showSelectionDialog();
                //         },
                //         onKeyPressFunction: () {
                //           if (_primaryContact?.type != null) {
                //             if (_primaryContact?.type ==
                //                 ContactInfoType.phone) {
                //               _primaryContact = ContactInfo(
                //                   type: ContactInfoType.phone,
                //                   value: Phone(
                //                       number: _contactController1.text,
                //                       countryCode: 1));
                //             } else {
                //               _primaryContact = ContactInfo(
                //                 type: ContactInfoType.email,
                //                 value: Email(address: _contactController1.text),
                //               );
                //             }
                //             setState(() {});
                //           }
                //           if (_secondaryContact != null) {
                //             if (_secondaryContact?.type ==
                //                 ContactInfoType.phone) {
                //               _secondaryContact = ContactInfo(
                //                   type: ContactInfoType.phone,
                //                   value: Phone(
                //                       number: _contactController2.text,
                //                       countryCode: 1));
                //             } else {
                //               _secondaryContact = ContactInfo(
                //                 type: ContactInfoType.email,
                //                 value: Email(address: _contactController2.text),
                //               );
                //             }
                //             setState(() {});
                //           }
                //         },
                //         focus: focus,
                //         controller: viewModel.controllerKeyboard,
                //         typeLayout: viewModel.typeLayout,
                //         keyboardLanguage: viewModel.userLanguage,
                //       ),
                //     ),
                //   ),
              ],
            )),
      );
    });
  }

  /// Displays a confirmation dialog if there are unsaved data
  /// when exiting the form.
  Future<bool> _onPop() async {
    if (!_isUnchanged()) {
      final shouldDiscard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          insetPadding: const EdgeInsets.all(10),
          title: const Text('Discard changes?'),
          content: const Text(
            'You have unsaved changes. Are you sure you want to discard them?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (context.mounted) {
                  showSnackBar(context, 'Changes discarded');
                }

                Navigator.of(context).pop(true);
              },
              child: const Text('Discard'),
            ),
            TextButton(
              onPressed: () {
                _onSubmit(context);
                Navigator.of(context).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );
      return shouldDiscard ?? false;
    }
    return true;
  }

  /// Field for primary/secondary/alternative contact.
  Widget _buildPriorityContactInfoField(
    String label,
    ContactInfo? contactInfo,
    TextEditingController controller,
    FocusNode focusNode,
    Function(ContactInfo?) onUpdate,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        if (contactInfo == null)
          Row(
            children: [
              OutlinedButton(
                onPressed: () => onUpdate(
                  const ContactInfo(
                    type: ContactInfoType.phone,
                    value: Phone(number: '', countryCode: 1),
                  ),
                ),
                child: const Text('Add phone'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => onUpdate(
                  const ContactInfo(
                    type: ContactInfoType.email,
                    value: Email(address: ''),
                  ),
                ),
                child: const Text('Add email'),
              ),
            ],
          )
        else
          Row(
            children: [
              _textField(contactInfo, onUpdate, controller, focusNode),
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => onUpdate(null),
              ),
            ],
          ),
      ],
    );
  }

  Widget _textField(ContactInfo contactInfo, Function(ContactInfo?) onUpdate,
      TextEditingController controller, FocusNode focusNode) {
    final viewModel = context.read(ProviderService.keyboardProvider);

    if (contactInfo.type == ContactInfoType.phone) {
      return Expanded(
        child: TextFormField(
          decoration: const InputDecoration(labelText: 'Phone'),
          focusNode: focusNode,
          controller: controller,
          onTap: () {
            focus = focusNode;
            viewModel.isKeyboardVisible = true;
            viewModel.controllerKeyboard = controller;
            viewModel.setState();
          },
          validator: phoneValidator,
        ),
      );
    } else {
      return Expanded(
        child: TextFormField(
          decoration: const InputDecoration(labelText: 'Email'),
          focusNode: focusNode,
          controller: controller,
          onTap: () {
            focus = focusNode;

            viewModel.isKeyboardVisible = true;
            viewModel.controllerKeyboard = controller;
            viewModel.setState();
          },
          validator: emailValidator,
        ),
      );
    }
  }

  Widget _buildPhoneFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...List.generate(
          _phones.length,
          (int index) {
            Phone phone = _phones[index];

            // Initialise controllers and focus nodes if not already initialized
            if (_phoneControllers.length <= index) {
              _phoneControllers.add(TextEditingController(text: phone.number));
              _phoneFocusNodes.add(FocusNode());
              _phoneLabelControllers
                  .add(TextEditingController(text: phone.label));
              _phoneLabelFocusNodes.add(FocusNode());
            }

            return Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _phoneLabelControllers[index],
                        focusNode: _phoneLabelFocusNodes[index],
                        decoration: const InputDecoration(labelText: 'Label'),
                        keyboardType: TextInputType.text,
                        onChanged: (String? phoneLabel) {
                          setState(() {
                            _phones[index] = Phone(
                                number: phone.number,
                                countryCode: phone.countryCode,
                                label: phoneLabel);
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _phoneControllers[index],
                        focusNode: _phoneFocusNodes[index],
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        decoration:
                            InputDecoration(labelText: 'Phone ${index + 1}'),
                        keyboardType: TextInputType.phone,
                        onChanged: (value) {
                          _phones[index] = Phone(
                            number: value,
                            countryCode: phone.countryCode,
                            label: _phoneLabelControllers[index].text,
                          );
                        },
                        validator: phoneValidator,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () {
                        setState(() {
                          _phones.removeAt(index);
                          _phoneControllers.removeAt(index);
                          _phoneFocusNodes.removeAt(index);
                          _phoneLabelControllers.removeAt(index);
                          _phoneLabelFocusNodes.removeAt(index);
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            );
          },
        ),
        OutlinedButton(
          onPressed: () {
            setState(() {
              _phones.add(const Phone(number: '', countryCode: 1, label: ''));
              _phoneControllers.add(TextEditingController());
              _phoneFocusNodes.add(FocusNode());
              _phoneLabelControllers.add(TextEditingController());
              _phoneLabelFocusNodes.add(FocusNode());
            });
          },
          child: const Text('Add phone'),
        ),
      ],
    );
  }

  Widget _buildEmailFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...List.generate(
          _emails.length,
          (int index) {
            Email email = _emails[index];

            // Initialise controllers and focus nodes if not already initialized
            if (_emailControllers.length <= index) {
              _emailControllers.add(TextEditingController(text: email.address));
              _emailFocusNodes.add(FocusNode());
              _emailLabelControllers
                  .add(TextEditingController(text: email.label));
              _emailLabelFocusNodes.add(FocusNode());
            }

            return Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _emailLabelControllers[index],
                        focusNode: _emailLabelFocusNodes[index],
                        decoration: const InputDecoration(labelText: 'Label'),
                        keyboardType: TextInputType.text,
                        onChanged: (String? emailLabel) {
                          setState(() => _emails[index] =
                              Email(address: email.address, label: emailLabel));
                        },
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _emailControllers[index],
                        focusNode: _emailFocusNodes[index],
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        decoration:
                            InputDecoration(labelText: 'Email ${index + 1}'),
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (value) => _emails[index] = Email(
                          address: value,
                          label: email.label,
                        ),
                        validator: emailValidator,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () {
                        setState(() {
                          _emails.removeAt(index);
                          _emailControllers.removeAt(index);
                          _emailFocusNodes.removeAt(index);
                          _emailLabelControllers.removeAt(index);
                          _emailLabelFocusNodes.removeAt(index);
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            );
          },
        ),
        OutlinedButton(
          onPressed: () {
            setState(() {
              _emails.add(const Email(address: '', label: ''));
              _emailControllers.add(TextEditingController());
              _emailFocusNodes.add(FocusNode());
              _emailLabelControllers.add(TextEditingController());
              _emailLabelFocusNodes.add(FocusNode());
            });
          },
          child: const Text('Add email'),
        ),
      ],
    );
  }

  ElevatedButton _buildSubmitButton() {
    return ElevatedButton(
      onPressed: () => _onSubmit(context),
      child: widget.contact != null
          ? const Text('Update contact')
          : const Text('Save contact'),
    );
  }

  /// Constructs and returns a [Contact] object using current form data.
  Contact _contactFromFormData() => Contact(
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        middleName: _middleNameController.text,
        company: _companyController.text,
        phones: _phones,
        emails: _emails,
        primaryContact: _primaryContact,
        secondaryContact: _secondaryContact,
        alternativeContact: _alternativeContact,
        profilePicture: _profilePicture,
        isFavourite: _isFavourite,
      );

  /// Form's submission logic.
  void _onSubmit(BuildContext context) async {
    if (_formKey.currentState!.validate()) {
      var contact = _contactFromFormData();

      // Is updating an existing contact.
      if (widget.contact != null) {
        contact = contact.copyWith(id: drift.Value(widget.contact!.id));
        // await Provider.of<ContactDatabase>(context, listen: false)
        //     .updateContact(contact);

        await context
            .read(ProviderService.contactDatabaseProvider)
            .updateContact(contact);

        if (context.mounted) showSnackBar(context, 'Contact updated');
      }

      // Is adding a new contact.
      else {
        // await Provider.of<ContactDatabase>(context, listen: false)
        //     .insertContact(contact);

        await context
            .read(ProviderService.contactDatabaseProvider)
            .insertContact(contact);
        if (context.mounted) showSnackBar(context, 'Contact added');
      }
      if (context.mounted) Navigator.pop(context);
    } else {
      // Invalid input, alert user.
      if (context.mounted) showSnackBar(context, 'Invalid inputs detected');
    }
  }

  // Dispose all controllers when the form is disposed.
  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _middleNameController.dispose();
    _companyController.dispose();

    // Dispose controllers and focus nodes for phone fields.
    for (var controller in _phoneControllers) {
      controller.dispose();
    }
    for (var focusNode in _phoneFocusNodes) {
      focusNode.dispose();
    }

    // Dispose controllers and focus nodes for email fields.
    for (var controller in _emailControllers) {
      controller.dispose();
    }
    for (var focusNode in _emailFocusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }
}
