import 'package:collection/collection.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_database.dart';

/// Compares two [Contact] object.
/// Return [true] if their values are all equal, EXCEPT for primary keys i.e id.
/// If update [Contact] schema, update this function too.
bool contactEquals(Contact? contact1, Contact? contact2) {
  if (contact1 == null || contact2 == null) {
    return contact1 == contact2;
  }

  Function listEquals = const DeepCollectionEquality().equals;

  return contact1.firstName == contact2.firstName &&
      contact1.middleName == contact2.middleName &&
      contact1.lastName == contact2.lastName &&
      contact1.company == contact2.company &&
      contact1.primaryContact == contact2.primaryContact &&
      contact1.secondaryContact == contact2.secondaryContact &&
      contact1.alternativeContact == contact2.alternativeContact &&
      listEquals(contact1.phones, contact2.phones) &&
      listEquals(contact1.emails, contact2.emails) &&
      contact1.profilePicture == contact2.profilePicture &&
      contact1.isFavourite == contact2.isFavourite;
}
