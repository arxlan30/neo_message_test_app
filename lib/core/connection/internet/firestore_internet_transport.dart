import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:http/http.dart' as http;
import 'package:neo_messaging_app/core/firebase/neo_firebase.dart';
import 'package:neo_messaging_app/core/firebase/neo_firestore_config.dart';
import 'package:neo_messaging_app/models/chat_models/chat_model.dart';
import 'package:neo_messaging_app/models/request_model.dart';
import 'package:uuid/uuid.dart';

/// Direct Firestore + Storage over device internet (iOS USB tether).
/// Same data as the Python server — no local IP or /send proxy.
class FirestoreInternetTransport {
  FirestoreInternetTransport._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static Future<String> sendLogin(Map<String, dynamic> body) async {
    await NeoFirebase.ensureInitialized();

    final neoId = body['neo_id']?.toString().trim() ?? '';
    final pin = body['pin']?.toString().trim() ?? '';
    if (neoId.isEmpty || pin.isEmpty) return 'false';

    final query = await _db
        .collection(NeoFirestoreConfig.usersCollection)
        .where(NeoFirestoreConfig.userNeoIdField, isEqualTo: neoId)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return 'false';

    final doc = query.docs.first;
    final data = doc.data();
    final storedPin =
        data[NeoFirestoreConfig.userPinField]?.toString().trim() ?? '';
    if (storedPin != pin) return 'false';

    return _formatLoginResponse(doc.id, data, neoId, pin);
  }

  static Future<bool> isReachable() async {
    try {
      await NeoFirebase.ensureInitialized();
      await _db
          .collection(NeoFirestoreConfig.usersCollection)
          .limit(1)
          .get(const GetOptions(source: Source.server));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<http.Response> chat(RequestModel body) async {
    await NeoFirebase.ensureInitialized();
    final json = body.toJson();
    json['sender'] = body.sender.toJson();
    if (body.receiver != null) {
      json['receiver'] = body.receiver!.toJson();
    }

    final requestType = body.requestType.name;
    final dataType = body.dataType.name;
    final senderId = body.sender.id;

    String result;
    if (requestType == 'get' && dataType == 'conversation') {
      result = await _getConversations(senderId);
    } else if (requestType == 'get' && dataType == 'contacts') {
      result = await _getContacts(senderId);
    } else if (requestType == 'get' && dataType == 'chat') {
      result = await _getMessages(
        body.chatId,
        body.sender,
        body.receiver,
      );
    } else if (requestType == 'post' && dataType == 'chat') {
      result = await _postMessage(json);
    } else {
      result = '[]';
    }

    if (result == 'false') {
      return http.Response('false', 400);
    }
    return http.Response(result, 200);
  }

  static Future<void> uploadChat(
    RequestModel body,
    File file,
  ) async {
    await NeoFirebase.ensureInitialized();

    final sender = body.sender;
    final receiver = body.receiver;
    if (receiver == null || body.message == null) {
      throw StateError('Missing receiver or message for upload');
    }

    final senderId = sender.id;
    final receiverId = receiver.id;
    var chatId = body.chatId;

    chatId = await _resolveChatId(chatId, senderId, receiverId) ?? '';
    final message = body.message!;
    final messageId = message.messageId.isNotEmpty
        ? message.messageId
        : const Uuid().v4();
    final filename = file.path.split(Platform.pathSeparator).last;
    final storagePath = 'chat_media/$chatId/$messageId/$filename';

    final ref = FirebaseStorage.instance.ref(storagePath);
    await ref.putFile(file);
    final mediaUrl = await ref.getDownloadURL();

    final msgJson = Map<String, dynamic>.from(message.toJson());
    final inner = Map<String, dynamic>.from(
      (msgJson['message'] as Map?)?.cast<String, dynamic>() ?? {},
    );
    inner['uri'] = mediaUrl;
    msgJson['message'] = inner;
    msgJson['messageId'] = messageId;

    await _postMessage({
      'chatId': chatId,
      'sender': sender.toJson(),
      'receiver': receiver.toJson(),
      'message': msgJson,
    });
  }

  static Future<http.Response> receive() async {
    final ok = await isReachable();
    return http.Response(ok ? 'ok' : 'unreachable', ok ? 200 : 503);
  }

  static String resolveMediaUrl(String remotePath) {
    final trimmed = remotePath.trim();
    if (trimmed.startsWith('http')) return trimmed;
    return trimmed;
  }

  static String _formatLoginResponse(
    String docId,
    Map<String, dynamic> user,
    String neoId,
    String pin,
  ) {
    String field(String key, [String defaultValue = '']) {
      final value = user[key] ?? defaultValue;
      return value.toString().replaceAll(',', ' ').replaceAll(': ', ' ');
    }

    final parts = [
      'docId: $docId',
      'name: ${field('name')}',
      'neo_id: $neoId',
      'pin: $pin',
      'image: ${field('image')}',
      'role: ${field('role', 'user')}',
      'about: ${field('about')}',
      'network_name: ${field('network_name')}',
      'registered_by: ${field('registered_by', 'self')}',
    ];
    return '{${parts.join(', ')}}';
  }

  static Future<String> _getConversations(String senderId) async {
    final query = await _db
        .collection(NeoFirestoreConfig.conversationsCollection)
        .where('participantIds', arrayContains: senderId)
        .get();

    final items = query.docs
        .map((doc) => _serializeConversation(doc.id, doc.data()))
        .toList();
    return jsonEncode(items);
  }

  static Future<String> _getContacts(String senderId) async {
    final snapshot =
        await _db.collection(NeoFirestoreConfig.usersCollection).get();
    final contacts = <Map<String, dynamic>>[];

    for (final doc in snapshot.docs) {
      if (doc.id == senderId) continue;
      contacts.add(_userDocToJson(doc.id, doc.data()));
    }

    contacts.sort(
      (a, b) => (a['name'] as String? ?? '')
          .toLowerCase()
          .compareTo((b['name'] as String? ?? '').toLowerCase()),
    );
    return jsonEncode(contacts);
  }

  static Future<String> _getMessages(
    String chatId,
    ChatParticipant sender,
    ChatParticipant? receiver,
  ) async {
    final senderId = sender.id;
    final receiverId = receiver?.id ?? '';
    final resolved =
        await _resolveChatId(chatId, senderId, receiverId) ?? '';
    if (resolved.isEmpty) return '[]';

    final ref = _db
        .collection(NeoFirestoreConfig.conversationsCollection)
        .doc(resolved)
        .collection(NeoFirestoreConfig.messagesSubcollection);

    QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await ref.orderBy('timestamp').get();
    } catch (_) {
      snapshot = await ref.get();
    }

    final docs = snapshot.docs.toList()
      ..sort((a, b) {
        final ta = _isoTimestamp(a.data()['timestamp']);
        final tb = _isoTimestamp(b.data()['timestamp']);
        return ta.compareTo(tb);
      });

    final messages =
        docs.map((d) => _serializeMessage(d.data())).toList();
    return jsonEncode(messages);
  }

  static Future<String> _postMessage(Map<String, dynamic> body) async {
    final messageRaw = body['message'];
    if (messageRaw == null) {
      return jsonEncode({'ok': false, 'error': 'missing message'});
    }

    final sender = Map<String, dynamic>.from(body['sender'] as Map);
    final receiver = Map<String, dynamic>.from(body['receiver'] as Map);
    final senderId = sender['id']?.toString() ?? '';
    final receiverId = receiver['id']?.toString() ?? '';
    var chatId = body['chatId']?.toString() ?? '';

    final message = messageRaw is Map<String, dynamic>
        ? messageRaw
        : Map<String, dynamic>.from(messageRaw as Map);

    final existing = await _resolveChatId(chatId, senderId, receiverId);
    final now = Timestamp.now();
    final msgType = _toFirestoreMessageType(message['type']?.toString() ?? 'text');
    final preview = _messagePreview(message, msgType);

    late DocumentReference<Map<String, dynamic>> convRef;
    if (existing != null && existing.isNotEmpty) {
      chatId = existing;
      convRef = _db
          .collection(NeoFirestoreConfig.conversationsCollection)
          .doc(chatId);
    } else {
      convRef = _db.collection(NeoFirestoreConfig.conversationsCollection).doc();
      chatId = convRef.id;
      await convRef.set({
        'chatId': chatId,
        'participantIds': [senderId, receiverId],
        'participants': [
          {
            'id': senderId,
            'name': sender['name'] ?? '',
            'image': sender['image'] ?? '',
          },
          {
            'id': receiverId,
            'name': receiver['name'] ?? '',
            'image': receiver['image'] ?? '',
          },
        ],
        'lastMessage': preview,
        'lastMessageTimestamp': now,
        'unreadCount': {senderId: 0, receiverId: 0},
      });
    }

    final messageId =
        message['messageId']?.toString() ?? const Uuid().v4();

    final stored = {
      'messageId': messageId,
      'senderId': message['senderId']?.toString() ?? senderId,
      'receiverId': message['receiverId']?.toString() ?? receiverId,
      'message': message['message'] ?? message,
      'timestamp': now,
      'type': msgType,
      'status': message['status']?.toString() ?? 'sent',
    };

    await convRef.set({
      'chatId': chatId,
      'lastMessage': preview,
      'lastMessageTimestamp': now,
      'unreadCount': {receiverId: FieldValue.increment(1)},
    }, SetOptions(merge: true));

    await convRef
        .collection(NeoFirestoreConfig.messagesSubcollection)
        .doc(messageId)
        .set(stored);

    return jsonEncode({'ok': true, 'chatId': chatId});
  }

  static Future<String?> _resolveChatId(
    String chatId,
    String senderId,
    String receiverId,
  ) async {
    if (chatId.isNotEmpty) return chatId;
    if (senderId.isEmpty || receiverId.isEmpty) return null;
    return _findChatBetweenUsers(senderId, receiverId);
  }

  static Future<String?> _findChatBetweenUsers(
    String userA,
    String userB,
  ) async {
    final query = await _db
        .collection(NeoFirestoreConfig.conversationsCollection)
        .where('participantIds', arrayContains: userA)
        .get();

    for (final doc in query.docs) {
      final ids = List<String>.from(doc.data()['participantIds'] ?? []);
      if (ids.contains(userB)) {
        final data = doc.data();
        return data['chatId']?.toString() ?? doc.id;
      }
    }
    return null;
  }

  static Map<String, dynamic> _serializeConversation(
    String docId,
    Map<String, dynamic> data,
  ) {
    return {
      'chatId': data['chatId'] ?? docId,
      'participants': data['participants'] ?? [],
      'participantIds': data['participantIds'] ?? [],
      'lastMessage': data['lastMessage'] ?? '',
      'lastMessageTimestamp': _isoTimestamp(data['lastMessageTimestamp']),
      'unreadCount': data['unreadCount'] ?? {},
    };
  }

  static Map<String, dynamic> _serializeMessage(Map<String, dynamic> data) {
    return {
      'messageId': data['messageId'] ?? '',
      'senderId': data['senderId'] ?? '',
      'receiverId': data['receiverId'] ?? '',
      'message': data['message'] ?? {},
      'timestamp': _isoTimestamp(data['timestamp']),
      'type': _normalizeMessageType(data['type']?.toString() ?? 'text'),
      'status': data['status'] ?? 'sent',
    };
  }

  static Map<String, dynamic> _userDocToJson(
    String docId,
    Map<String, dynamic> data,
  ) {
    return {
      'docId': docId,
      'name': data['name'] ?? '',
      'neo_id': data['neo_id'] ?? '',
      'pin': data['pin'] ?? '',
      'image': data['image'] ?? '',
      'role': data['role'] ?? 'user',
      'about': data['about'] ?? '',
      'network_name': data['network_name'] ?? '',
      'registered_by': data['registered_by'] ?? 'self',
      'recovery_pass': data['recovery_pass'] ?? '',
    };
  }

  static String _normalizeMessageType(String raw) {
    if (raw.startsWith('MessageType.')) {
      return raw.split('.').last;
    }
    return raw;
  }

  static String _toFirestoreMessageType(String appType) {
    return 'MessageType.${_normalizeMessageType(appType)}';
  }

  static String _messagePreview(Map<String, dynamic> message, String msgType) {
    final inner = message['message'] is Map
        ? Map<String, dynamic>.from(message['message'] as Map)
        : message;
    if (_normalizeMessageType(msgType) == 'text') {
      return (inner['text']?.toString() ?? '').substring(
        0,
        (inner['text']?.toString() ?? '').length.clamp(0, 200),
      );
    }
    return '[${_normalizeMessageType(msgType)}]';
  }

  static String _isoTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is DateTime) return value.toIso8601String();
    return value?.toString() ?? DateTime.now().toUtc().toIso8601String();
  }
}
