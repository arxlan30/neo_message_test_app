// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contact_database.dart';

// ignore_for_file: type=lint
class $ContactsTable extends Contacts with TableInfo<$ContactsTable, Contact> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ContactsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, true,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _firstNameMeta =
      const VerificationMeta('firstName');
  @override
  late final GeneratedColumn<String> firstName = GeneratedColumn<String>(
      'first_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _lastNameMeta =
      const VerificationMeta('lastName');
  @override
  late final GeneratedColumn<String> lastName = GeneratedColumn<String>(
      'last_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _middleNameMeta =
      const VerificationMeta('middleName');
  @override
  late final GeneratedColumn<String> middleName = GeneratedColumn<String>(
      'middle_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _companyMeta =
      const VerificationMeta('company');
  @override
  late final GeneratedColumn<String> company = GeneratedColumn<String>(
      'company', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _primaryContactMeta =
      const VerificationMeta('primaryContact');
  @override
  late final GeneratedColumnWithTypeConverter<ContactInfo?, String>
      primaryContact = GeneratedColumn<String>(
              'primary_contact', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<ContactInfo?>($ContactsTable.$converterprimaryContact);
  static const VerificationMeta _secondaryContactMeta =
      const VerificationMeta('secondaryContact');
  @override
  late final GeneratedColumnWithTypeConverter<ContactInfo?, String>
      secondaryContact = GeneratedColumn<String>(
              'secondary_contact', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<ContactInfo?>(
              $ContactsTable.$convertersecondaryContact);
  static const VerificationMeta _alternativeContactMeta =
      const VerificationMeta('alternativeContact');
  @override
  late final GeneratedColumnWithTypeConverter<ContactInfo?, String>
      alternativeContact = GeneratedColumn<String>(
              'alternative_contact', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<ContactInfo?>(
              $ContactsTable.$converteralternativeContact);
  static const VerificationMeta _phonesMeta = const VerificationMeta('phones');
  @override
  late final GeneratedColumnWithTypeConverter<List<Phone>, String> phones =
      GeneratedColumn<String>('phones', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('[]'))
          .withConverter<List<Phone>>($ContactsTable.$converterphones);
  static const VerificationMeta _emailsMeta = const VerificationMeta('emails');
  @override
  late final GeneratedColumnWithTypeConverter<List<Email>, String> emails =
      GeneratedColumn<String>('emails', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('[]'))
          .withConverter<List<Email>>($ContactsTable.$converteremails);
  static const VerificationMeta _profilePictureMeta =
      const VerificationMeta('profilePicture');
  @override
  late final GeneratedColumn<String> profilePicture = GeneratedColumn<String>(
      'profile_picture', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _isFavouriteMeta =
      const VerificationMeta('isFavourite');
  @override
  late final GeneratedColumn<int> isFavourite = GeneratedColumn<int>(
      'is_favourite', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        firstName,
        lastName,
        middleName,
        company,
        primaryContact,
        secondaryContact,
        alternativeContact,
        phones,
        emails,
        profilePicture,
        isFavourite
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'contacts';
  @override
  VerificationContext validateIntegrity(Insertable<Contact> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('first_name')) {
      context.handle(_firstNameMeta,
          firstName.isAcceptableOrUnknown(data['first_name']!, _firstNameMeta));
    } else if (isInserting) {
      context.missing(_firstNameMeta);
    }
    if (data.containsKey('last_name')) {
      context.handle(_lastNameMeta,
          lastName.isAcceptableOrUnknown(data['last_name']!, _lastNameMeta));
    }
    if (data.containsKey('middle_name')) {
      context.handle(
          _middleNameMeta,
          middleName.isAcceptableOrUnknown(
              data['middle_name']!, _middleNameMeta));
    }
    if (data.containsKey('company')) {
      context.handle(_companyMeta,
          company.isAcceptableOrUnknown(data['company']!, _companyMeta));
    }
    context.handle(_primaryContactMeta, const VerificationResult.success());
    context.handle(_secondaryContactMeta, const VerificationResult.success());
    context.handle(_alternativeContactMeta, const VerificationResult.success());
    context.handle(_phonesMeta, const VerificationResult.success());
    context.handle(_emailsMeta, const VerificationResult.success());
    if (data.containsKey('profile_picture')) {
      context.handle(
          _profilePictureMeta,
          profilePicture.isAcceptableOrUnknown(
              data['profile_picture']!, _profilePictureMeta));
    }
    if (data.containsKey('is_favourite')) {
      context.handle(
          _isFavouriteMeta,
          isFavourite.isAcceptableOrUnknown(
              data['is_favourite']!, _isFavouriteMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Contact map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Contact(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id']),
      firstName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}first_name'])!,
      lastName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_name'])!,
      middleName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}middle_name'])!,
      company: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company'])!,
      primaryContact: $ContactsTable.$converterprimaryContact.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}primary_contact'])),
      secondaryContact: $ContactsTable.$convertersecondaryContact.fromSql(
          attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}secondary_contact'])),
      alternativeContact: $ContactsTable.$converteralternativeContact.fromSql(
          attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}alternative_contact'])),
      phones: $ContactsTable.$converterphones.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}phones'])!),
      emails: $ContactsTable.$converteremails.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}emails'])!),
      profilePicture: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}profile_picture'])!,
      isFavourite: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_favourite'])!,
    );
  }

  @override
  $ContactsTable createAlias(String alias) {
    return $ContactsTable(attachedDatabase, alias);
  }

  static TypeConverter<ContactInfo?, String?> $converterprimaryContact =
      const NullAwareTypeConverter.wrap(ContactInfoConverter());
  static TypeConverter<ContactInfo?, String?> $convertersecondaryContact =
      const NullAwareTypeConverter.wrap(ContactInfoConverter());
  static TypeConverter<ContactInfo?, String?> $converteralternativeContact =
      const NullAwareTypeConverter.wrap(ContactInfoConverter());
  static TypeConverter<List<Phone>, String> $converterphones =
      const PhoneListConverter();
  static TypeConverter<List<Email>, String> $converteremails =
      const EmailListConverter();
}

class Contact extends DataClass implements Insertable<Contact> {
  final int? id;
  final String firstName;
  final String lastName;
  final String middleName;
  final String company;
  final ContactInfo? primaryContact;
  final ContactInfo? secondaryContact;
  final ContactInfo? alternativeContact;
  final List<Phone> phones;
  final List<Email> emails;
  final String profilePicture;
  final int isFavourite;
  const Contact(
      {this.id,
      required this.firstName,
      required this.lastName,
      required this.middleName,
      required this.company,
      this.primaryContact,
      this.secondaryContact,
      this.alternativeContact,
      required this.phones,
      required this.emails,
      required this.profilePicture,
      required this.isFavourite});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || id != null) {
      map['id'] = Variable<int>(id);
    }
    map['first_name'] = Variable<String>(firstName);
    map['last_name'] = Variable<String>(lastName);
    map['middle_name'] = Variable<String>(middleName);
    map['company'] = Variable<String>(company);
    if (!nullToAbsent || primaryContact != null) {
      map['primary_contact'] = Variable<String>(
          $ContactsTable.$converterprimaryContact.toSql(primaryContact));
    }
    if (!nullToAbsent || secondaryContact != null) {
      map['secondary_contact'] = Variable<String>(
          $ContactsTable.$convertersecondaryContact.toSql(secondaryContact));
    }
    if (!nullToAbsent || alternativeContact != null) {
      map['alternative_contact'] = Variable<String>($ContactsTable
          .$converteralternativeContact
          .toSql(alternativeContact));
    }
    {
      map['phones'] =
          Variable<String>($ContactsTable.$converterphones.toSql(phones));
    }
    {
      map['emails'] =
          Variable<String>($ContactsTable.$converteremails.toSql(emails));
    }
    map['profile_picture'] = Variable<String>(profilePicture);
    map['is_favourite'] = Variable<int>(isFavourite);
    return map;
  }

  ContactsCompanion toCompanion(bool nullToAbsent) {
    return ContactsCompanion(
      id: id == null && nullToAbsent ? const Value.absent() : Value(id),
      firstName: Value(firstName),
      lastName: Value(lastName),
      middleName: Value(middleName),
      company: Value(company),
      primaryContact: primaryContact == null && nullToAbsent
          ? const Value.absent()
          : Value(primaryContact),
      secondaryContact: secondaryContact == null && nullToAbsent
          ? const Value.absent()
          : Value(secondaryContact),
      alternativeContact: alternativeContact == null && nullToAbsent
          ? const Value.absent()
          : Value(alternativeContact),
      phones: Value(phones),
      emails: Value(emails),
      profilePicture: Value(profilePicture),
      isFavourite: Value(isFavourite),
    );
  }

  factory Contact.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Contact(
      id: serializer.fromJson<int?>(json['id']),
      firstName: serializer.fromJson<String>(json['firstName']),
      lastName: serializer.fromJson<String>(json['lastName']),
      middleName: serializer.fromJson<String>(json['middleName']),
      company: serializer.fromJson<String>(json['company']),
      primaryContact: serializer.fromJson<ContactInfo?>(json['primaryContact']),
      secondaryContact:
          serializer.fromJson<ContactInfo?>(json['secondaryContact']),
      alternativeContact:
          serializer.fromJson<ContactInfo?>(json['alternativeContact']),
      phones: serializer.fromJson<List<Phone>>(json['phones']),
      emails: serializer.fromJson<List<Email>>(json['emails']),
      profilePicture: serializer.fromJson<String>(json['profilePicture']),
      isFavourite: serializer.fromJson<int>(json['isFavourite']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int?>(id),
      'firstName': serializer.toJson<String>(firstName),
      'lastName': serializer.toJson<String>(lastName),
      'middleName': serializer.toJson<String>(middleName),
      'company': serializer.toJson<String>(company),
      'primaryContact': serializer.toJson<ContactInfo?>(primaryContact),
      'secondaryContact': serializer.toJson<ContactInfo?>(secondaryContact),
      'alternativeContact': serializer.toJson<ContactInfo?>(alternativeContact),
      'phones': serializer.toJson<List<Phone>>(phones),
      'emails': serializer.toJson<List<Email>>(emails),
      'profilePicture': serializer.toJson<String>(profilePicture),
      'isFavourite': serializer.toJson<int>(isFavourite),
    };
  }

  Contact copyWith(
          {Value<int?> id = const Value.absent(),
          String? firstName,
          String? lastName,
          String? middleName,
          String? company,
          Value<ContactInfo?> primaryContact = const Value.absent(),
          Value<ContactInfo?> secondaryContact = const Value.absent(),
          Value<ContactInfo?> alternativeContact = const Value.absent(),
          List<Phone>? phones,
          List<Email>? emails,
          String? profilePicture,
          int? isFavourite}) =>
      Contact(
        id: id.present ? id.value : this.id,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        middleName: middleName ?? this.middleName,
        company: company ?? this.company,
        primaryContact:
            primaryContact.present ? primaryContact.value : this.primaryContact,
        secondaryContact: secondaryContact.present
            ? secondaryContact.value
            : this.secondaryContact,
        alternativeContact: alternativeContact.present
            ? alternativeContact.value
            : this.alternativeContact,
        phones: phones ?? this.phones,
        emails: emails ?? this.emails,
        profilePicture: profilePicture ?? this.profilePicture,
        isFavourite: isFavourite ?? this.isFavourite,
      );
  Contact copyWithCompanion(ContactsCompanion data) {
    return Contact(
      id: data.id.present ? data.id.value : this.id,
      firstName: data.firstName.present ? data.firstName.value : this.firstName,
      lastName: data.lastName.present ? data.lastName.value : this.lastName,
      middleName:
          data.middleName.present ? data.middleName.value : this.middleName,
      company: data.company.present ? data.company.value : this.company,
      primaryContact: data.primaryContact.present
          ? data.primaryContact.value
          : this.primaryContact,
      secondaryContact: data.secondaryContact.present
          ? data.secondaryContact.value
          : this.secondaryContact,
      alternativeContact: data.alternativeContact.present
          ? data.alternativeContact.value
          : this.alternativeContact,
      phones: data.phones.present ? data.phones.value : this.phones,
      emails: data.emails.present ? data.emails.value : this.emails,
      profilePicture: data.profilePicture.present
          ? data.profilePicture.value
          : this.profilePicture,
      isFavourite:
          data.isFavourite.present ? data.isFavourite.value : this.isFavourite,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Contact(')
          ..write('id: $id, ')
          ..write('firstName: $firstName, ')
          ..write('lastName: $lastName, ')
          ..write('middleName: $middleName, ')
          ..write('company: $company, ')
          ..write('primaryContact: $primaryContact, ')
          ..write('secondaryContact: $secondaryContact, ')
          ..write('alternativeContact: $alternativeContact, ')
          ..write('phones: $phones, ')
          ..write('emails: $emails, ')
          ..write('profilePicture: $profilePicture, ')
          ..write('isFavourite: $isFavourite')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      firstName,
      lastName,
      middleName,
      company,
      primaryContact,
      secondaryContact,
      alternativeContact,
      phones,
      emails,
      profilePicture,
      isFavourite);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Contact &&
          other.id == this.id &&
          other.firstName == this.firstName &&
          other.lastName == this.lastName &&
          other.middleName == this.middleName &&
          other.company == this.company &&
          other.primaryContact == this.primaryContact &&
          other.secondaryContact == this.secondaryContact &&
          other.alternativeContact == this.alternativeContact &&
          other.phones == this.phones &&
          other.emails == this.emails &&
          other.profilePicture == this.profilePicture &&
          other.isFavourite == this.isFavourite);
}

class ContactsCompanion extends UpdateCompanion<Contact> {
  final Value<int?> id;
  final Value<String> firstName;
  final Value<String> lastName;
  final Value<String> middleName;
  final Value<String> company;
  final Value<ContactInfo?> primaryContact;
  final Value<ContactInfo?> secondaryContact;
  final Value<ContactInfo?> alternativeContact;
  final Value<List<Phone>> phones;
  final Value<List<Email>> emails;
  final Value<String> profilePicture;
  final Value<int> isFavourite;
  const ContactsCompanion({
    this.id = const Value.absent(),
    this.firstName = const Value.absent(),
    this.lastName = const Value.absent(),
    this.middleName = const Value.absent(),
    this.company = const Value.absent(),
    this.primaryContact = const Value.absent(),
    this.secondaryContact = const Value.absent(),
    this.alternativeContact = const Value.absent(),
    this.phones = const Value.absent(),
    this.emails = const Value.absent(),
    this.profilePicture = const Value.absent(),
    this.isFavourite = const Value.absent(),
  });
  ContactsCompanion.insert({
    this.id = const Value.absent(),
    required String firstName,
    this.lastName = const Value.absent(),
    this.middleName = const Value.absent(),
    this.company = const Value.absent(),
    this.primaryContact = const Value.absent(),
    this.secondaryContact = const Value.absent(),
    this.alternativeContact = const Value.absent(),
    this.phones = const Value.absent(),
    this.emails = const Value.absent(),
    this.profilePicture = const Value.absent(),
    this.isFavourite = const Value.absent(),
  }) : firstName = Value(firstName);
  static Insertable<Contact> custom({
    Expression<int>? id,
    Expression<String>? firstName,
    Expression<String>? lastName,
    Expression<String>? middleName,
    Expression<String>? company,
    Expression<String>? primaryContact,
    Expression<String>? secondaryContact,
    Expression<String>? alternativeContact,
    Expression<String>? phones,
    Expression<String>? emails,
    Expression<String>? profilePicture,
    Expression<int>? isFavourite,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (firstName != null) 'first_name': firstName,
      if (lastName != null) 'last_name': lastName,
      if (middleName != null) 'middle_name': middleName,
      if (company != null) 'company': company,
      if (primaryContact != null) 'primary_contact': primaryContact,
      if (secondaryContact != null) 'secondary_contact': secondaryContact,
      if (alternativeContact != null) 'alternative_contact': alternativeContact,
      if (phones != null) 'phones': phones,
      if (emails != null) 'emails': emails,
      if (profilePicture != null) 'profile_picture': profilePicture,
      if (isFavourite != null) 'is_favourite': isFavourite,
    });
  }

  ContactsCompanion copyWith(
      {Value<int?>? id,
      Value<String>? firstName,
      Value<String>? lastName,
      Value<String>? middleName,
      Value<String>? company,
      Value<ContactInfo?>? primaryContact,
      Value<ContactInfo?>? secondaryContact,
      Value<ContactInfo?>? alternativeContact,
      Value<List<Phone>>? phones,
      Value<List<Email>>? emails,
      Value<String>? profilePicture,
      Value<int>? isFavourite}) {
    return ContactsCompanion(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      middleName: middleName ?? this.middleName,
      company: company ?? this.company,
      primaryContact: primaryContact ?? this.primaryContact,
      secondaryContact: secondaryContact ?? this.secondaryContact,
      alternativeContact: alternativeContact ?? this.alternativeContact,
      phones: phones ?? this.phones,
      emails: emails ?? this.emails,
      profilePicture: profilePicture ?? this.profilePicture,
      isFavourite: isFavourite ?? this.isFavourite,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (firstName.present) {
      map['first_name'] = Variable<String>(firstName.value);
    }
    if (lastName.present) {
      map['last_name'] = Variable<String>(lastName.value);
    }
    if (middleName.present) {
      map['middle_name'] = Variable<String>(middleName.value);
    }
    if (company.present) {
      map['company'] = Variable<String>(company.value);
    }
    if (primaryContact.present) {
      map['primary_contact'] = Variable<String>(
          $ContactsTable.$converterprimaryContact.toSql(primaryContact.value));
    }
    if (secondaryContact.present) {
      map['secondary_contact'] = Variable<String>($ContactsTable
          .$convertersecondaryContact
          .toSql(secondaryContact.value));
    }
    if (alternativeContact.present) {
      map['alternative_contact'] = Variable<String>($ContactsTable
          .$converteralternativeContact
          .toSql(alternativeContact.value));
    }
    if (phones.present) {
      map['phones'] =
          Variable<String>($ContactsTable.$converterphones.toSql(phones.value));
    }
    if (emails.present) {
      map['emails'] =
          Variable<String>($ContactsTable.$converteremails.toSql(emails.value));
    }
    if (profilePicture.present) {
      map['profile_picture'] = Variable<String>(profilePicture.value);
    }
    if (isFavourite.present) {
      map['is_favourite'] = Variable<int>(isFavourite.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ContactsCompanion(')
          ..write('id: $id, ')
          ..write('firstName: $firstName, ')
          ..write('lastName: $lastName, ')
          ..write('middleName: $middleName, ')
          ..write('company: $company, ')
          ..write('primaryContact: $primaryContact, ')
          ..write('secondaryContact: $secondaryContact, ')
          ..write('alternativeContact: $alternativeContact, ')
          ..write('phones: $phones, ')
          ..write('emails: $emails, ')
          ..write('profilePicture: $profilePicture, ')
          ..write('isFavourite: $isFavourite')
          ..write(')'))
        .toString();
  }
}

abstract class _$ContactDatabase extends GeneratedDatabase {
  _$ContactDatabase(QueryExecutor e) : super(e);
  $ContactDatabaseManager get managers => $ContactDatabaseManager(this);
  late final $ContactsTable contacts = $ContactsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [contacts];
}

typedef $$ContactsTableCreateCompanionBuilder = ContactsCompanion Function({
  Value<int?> id,
  required String firstName,
  Value<String> lastName,
  Value<String> middleName,
  Value<String> company,
  Value<ContactInfo?> primaryContact,
  Value<ContactInfo?> secondaryContact,
  Value<ContactInfo?> alternativeContact,
  Value<List<Phone>> phones,
  Value<List<Email>> emails,
  Value<String> profilePicture,
  Value<int> isFavourite,
});
typedef $$ContactsTableUpdateCompanionBuilder = ContactsCompanion Function({
  Value<int?> id,
  Value<String> firstName,
  Value<String> lastName,
  Value<String> middleName,
  Value<String> company,
  Value<ContactInfo?> primaryContact,
  Value<ContactInfo?> secondaryContact,
  Value<ContactInfo?> alternativeContact,
  Value<List<Phone>> phones,
  Value<List<Email>> emails,
  Value<String> profilePicture,
  Value<int> isFavourite,
});

class $$ContactsTableFilterComposer
    extends FilterComposer<_$ContactDatabase, $ContactsTable> {
  $$ContactsTableFilterComposer(super.$state);
  ColumnFilters<int> get id => $state.composableBuilder(
      column: $state.table.id,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get firstName => $state.composableBuilder(
      column: $state.table.firstName,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get lastName => $state.composableBuilder(
      column: $state.table.lastName,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get middleName => $state.composableBuilder(
      column: $state.table.middleName,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get company => $state.composableBuilder(
      column: $state.table.company,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnWithTypeConverterFilters<ContactInfo?, ContactInfo, String>
      get primaryContact => $state.composableBuilder(
          column: $state.table.primaryContact,
          builder: (column, joinBuilders) => ColumnWithTypeConverterFilters(
              column,
              joinBuilders: joinBuilders));

  ColumnWithTypeConverterFilters<ContactInfo?, ContactInfo, String>
      get secondaryContact => $state.composableBuilder(
          column: $state.table.secondaryContact,
          builder: (column, joinBuilders) => ColumnWithTypeConverterFilters(
              column,
              joinBuilders: joinBuilders));

  ColumnWithTypeConverterFilters<ContactInfo?, ContactInfo, String>
      get alternativeContact => $state.composableBuilder(
          column: $state.table.alternativeContact,
          builder: (column, joinBuilders) => ColumnWithTypeConverterFilters(
              column,
              joinBuilders: joinBuilders));

  ColumnWithTypeConverterFilters<List<Phone>, List<Phone>, String> get phones =>
      $state.composableBuilder(
          column: $state.table.phones,
          builder: (column, joinBuilders) => ColumnWithTypeConverterFilters(
              column,
              joinBuilders: joinBuilders));

  ColumnWithTypeConverterFilters<List<Email>, List<Email>, String> get emails =>
      $state.composableBuilder(
          column: $state.table.emails,
          builder: (column, joinBuilders) => ColumnWithTypeConverterFilters(
              column,
              joinBuilders: joinBuilders));

  ColumnFilters<String> get profilePicture => $state.composableBuilder(
      column: $state.table.profilePicture,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<int> get isFavourite => $state.composableBuilder(
      column: $state.table.isFavourite,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));
}

class $$ContactsTableOrderingComposer
    extends OrderingComposer<_$ContactDatabase, $ContactsTable> {
  $$ContactsTableOrderingComposer(super.$state);
  ColumnOrderings<int> get id => $state.composableBuilder(
      column: $state.table.id,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get firstName => $state.composableBuilder(
      column: $state.table.firstName,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get lastName => $state.composableBuilder(
      column: $state.table.lastName,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get middleName => $state.composableBuilder(
      column: $state.table.middleName,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get company => $state.composableBuilder(
      column: $state.table.company,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get primaryContact => $state.composableBuilder(
      column: $state.table.primaryContact,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get secondaryContact => $state.composableBuilder(
      column: $state.table.secondaryContact,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get alternativeContact => $state.composableBuilder(
      column: $state.table.alternativeContact,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get phones => $state.composableBuilder(
      column: $state.table.phones,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get emails => $state.composableBuilder(
      column: $state.table.emails,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get profilePicture => $state.composableBuilder(
      column: $state.table.profilePicture,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<int> get isFavourite => $state.composableBuilder(
      column: $state.table.isFavourite,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));
}

class $$ContactsTableTableManager extends RootTableManager<
    _$ContactDatabase,
    $ContactsTable,
    Contact,
    $$ContactsTableFilterComposer,
    $$ContactsTableOrderingComposer,
    $$ContactsTableCreateCompanionBuilder,
    $$ContactsTableUpdateCompanionBuilder,
    (Contact, BaseReferences<_$ContactDatabase, $ContactsTable, Contact>),
    Contact,
    PrefetchHooks Function()> {
  $$ContactsTableTableManager(_$ContactDatabase db, $ContactsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          filteringComposer:
              $$ContactsTableFilterComposer(ComposerState(db, table)),
          orderingComposer:
              $$ContactsTableOrderingComposer(ComposerState(db, table)),
          updateCompanionCallback: ({
            Value<int?> id = const Value.absent(),
            Value<String> firstName = const Value.absent(),
            Value<String> lastName = const Value.absent(),
            Value<String> middleName = const Value.absent(),
            Value<String> company = const Value.absent(),
            Value<ContactInfo?> primaryContact = const Value.absent(),
            Value<ContactInfo?> secondaryContact = const Value.absent(),
            Value<ContactInfo?> alternativeContact = const Value.absent(),
            Value<List<Phone>> phones = const Value.absent(),
            Value<List<Email>> emails = const Value.absent(),
            Value<String> profilePicture = const Value.absent(),
            Value<int> isFavourite = const Value.absent(),
          }) =>
              ContactsCompanion(
            id: id,
            firstName: firstName,
            lastName: lastName,
            middleName: middleName,
            company: company,
            primaryContact: primaryContact,
            secondaryContact: secondaryContact,
            alternativeContact: alternativeContact,
            phones: phones,
            emails: emails,
            profilePicture: profilePicture,
            isFavourite: isFavourite,
          ),
          createCompanionCallback: ({
            Value<int?> id = const Value.absent(),
            required String firstName,
            Value<String> lastName = const Value.absent(),
            Value<String> middleName = const Value.absent(),
            Value<String> company = const Value.absent(),
            Value<ContactInfo?> primaryContact = const Value.absent(),
            Value<ContactInfo?> secondaryContact = const Value.absent(),
            Value<ContactInfo?> alternativeContact = const Value.absent(),
            Value<List<Phone>> phones = const Value.absent(),
            Value<List<Email>> emails = const Value.absent(),
            Value<String> profilePicture = const Value.absent(),
            Value<int> isFavourite = const Value.absent(),
          }) =>
              ContactsCompanion.insert(
            id: id,
            firstName: firstName,
            lastName: lastName,
            middleName: middleName,
            company: company,
            primaryContact: primaryContact,
            secondaryContact: secondaryContact,
            alternativeContact: alternativeContact,
            phones: phones,
            emails: emails,
            profilePicture: profilePicture,
            isFavourite: isFavourite,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ContactsTableProcessedTableManager = ProcessedTableManager<
    _$ContactDatabase,
    $ContactsTable,
    Contact,
    $$ContactsTableFilterComposer,
    $$ContactsTableOrderingComposer,
    $$ContactsTableCreateCompanionBuilder,
    $$ContactsTableUpdateCompanionBuilder,
    (Contact, BaseReferences<_$ContactDatabase, $ContactsTable, Contact>),
    Contact,
    PrefetchHooks Function()>;

class $ContactDatabaseManager {
  final _$ContactDatabase _db;
  $ContactDatabaseManager(this._db);
  $$ContactsTableTableManager get contacts =>
      $$ContactsTableTableManager(_db, _db.contacts);
}
