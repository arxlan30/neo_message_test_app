import 'chat_models/chat_model.dart';
import 'chat_models/message_model.dart';

class RequestModel {
  final RequestType requestType;
  final MessageModel? message;
  final ChatParticipant sender;
  final ChatParticipant? receiver;
  final String chatId;
  final DataType dataType;

  RequestModel({
    required this.requestType,
    this.message,
    this.chatId = "",
    required this.sender,
    this.receiver,
    required this.dataType,
  });

  factory RequestModel.fromJson(Map<String, dynamic> json) {
    return RequestModel(
      chatId: json['chatId'],
      requestType: _requestTypeFromString(json['request_type']),
      message: json['message'] != null
          ? MessageModel.fromMap(json['message'])
          : null,
      // ✅ Null-safe parsing      chatId: json['chatId'],
      sender: ChatParticipant.fromMap(json['sender']),
      receiver: ChatParticipant.fromMap(json['receiver']),
      dataType: _dataTypeFromString(json['data_type']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'request_type': requestType.name,
      'chatId': chatId,
      'message': message?.toJson(), // ✅ Only if message is not null

      'sender': sender,
      'receiver': receiver,
      'data_type': dataType.name,
    };
  }

  static RequestType _requestTypeFromString(String type) {
    return RequestType.values.firstWhere((e) => e.name == type);
  }

  static DataType _dataTypeFromString(String type) {
    return DataType.values.firstWhere((e) => e.name == type);
  }
}

enum RequestType { get, post }

enum DataType { conversation, chat, message, contacts }
