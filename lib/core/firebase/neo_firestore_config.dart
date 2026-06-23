/// Firestore collection / field names (matches server/.env.example).
class NeoFirestoreConfig {
  NeoFirestoreConfig._();

  static const projectId = 'neoone-d3486';
  static const storageBucket = 'neoone-d3486.firebasestorage.app';

  static const usersCollection = 'user';
  static const conversationsCollection = 'chat';
  static const messagesSubcollection = 'messages';

  static const userNeoIdField = 'neo_id';
  static const userPinField = 'pin';
}
