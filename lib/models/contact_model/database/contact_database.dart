import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_email.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_info.dart';
import 'package:neo_messaging_app/models/contact_model/database/contact_phone.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:io';

part 'contact_database.g.dart';

/// Define the Contacts table.
class Contacts extends Table {
  // Primary key.
  IntColumn get id => integer().autoIncrement().nullable()();

  // First name is the minimum info required to add a contact.
  TextColumn get firstName => text()();

  TextColumn get lastName => text().withDefault(const Constant(''))();

  TextColumn get middleName => text().withDefault(const Constant(''))();

  TextColumn get company => text().withDefault(const Constant(''))();

  // Can be of any type of defined contact methods.
  TextColumn get primaryContact => text()
      .map(const NullAwareTypeConverter.wrap(ContactInfoConverter()))
      .nullable()();

  TextColumn get secondaryContact => text()
      .map(const NullAwareTypeConverter.wrap(ContactInfoConverter()))
      .nullable()();

  TextColumn get alternativeContact => text()
      .map(const NullAwareTypeConverter.wrap(ContactInfoConverter()))
      .nullable()();

  // Default to empty list.
  TextColumn get phones => text()
      .map(const PhoneListConverter())
      .withDefault(const Constant('[]'))();

  TextColumn get emails => text()
      .map(const EmailListConverter())
      .withDefault(const Constant('[]'))();

  TextColumn get profilePicture => text().withDefault(const Constant(''))();

  IntColumn get isFavourite => integer().withDefault(const Constant(0))();
}

/// Create the contact database.
@DriftDatabase(tables: [Contacts])
class ContactDatabase extends _$ContactDatabase {
  ContactDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 1;

  // Insert a contact.
  Future<int> insertContact(Contact contact) =>
      into(contacts).insert(contact.toCompanion(true));

  // Get all contacts.
  Future<List<Contact>> getAllContacts() => select(contacts).get();

  // Get a contact by ID.
  Future<Contact?> getContactById(int id) async {
    final query = select(contacts)..where((tbl) => tbl.id.equals(id));
    return await query.getSingleOrNull();
  }

  // Update a contact.
  Future<bool> updateContact(Contact contact) =>
      update(contacts).replace(contact.toCompanion(false));

  // Set isFavorite to favouriteStatus. 1 for favourite, 0 otherwise.
  Future<int> updateFavoriteStatus(int id, int favouriteStatus) {
    final updateQuery = (update(contacts)..where((tbl) => tbl.id.equals(id)))
        .write(ContactsCompanion(
      isFavourite: Value(favouriteStatus),
    ));
    return updateQuery;
  }

  // Delete a contact.
  Future<int> deleteContact(int id) =>
      (delete(contacts)..where((tbl) => tbl.id.equals(id))).go();

  // Create a stream of contacts to display in the UI.
  Stream<List<Contact>> watchAllContacts() => select(contacts).watch();

  // Create a stream that watches a contact by ID.
  Stream<Contact?> watchContactById(int id) {
    final query = select(contacts)..where((tbl) => tbl.id.equals(id));
    return query.watchSingleOrNull();
  }

  // TESTING ONLY: Clear all tables from the database.
  Future<void> clearAllTables() async {
    if (kDebugMode) {
      final tables = allTables;
      for (final table in tables) {
        await delete(table).go();
      }
      print('cleared db');
    }
  }

  // TESTING ONLY: Delete the database file.
  void deleteDatabase() async {
    if (kDebugMode) {
      final dbFolder = await getApplicationSupportDirectory();
      final file = File(p.join(dbFolder.path, 'contacts.sqlite'));

      if (await file.exists()) {
        await file.delete();
      }

      print('deleted db file');
    }
  }
}

/// Open the database.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationSupportDirectory();
    final file = File(p.join(dbFolder.path, 'contacts.sqlite'));
    return NativeDatabase.createBackgroundConnection(file);
  });
}
