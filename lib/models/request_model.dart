class RequestModel {
  final RequestType requestType;
  final String message;
  final String senderId;
  final String receiverId;
  final DataType dataType;

  RequestModel({
    required this.requestType,
    this.message = "",
    required this.senderId,
    this.receiverId = "",
    required this.dataType,
  });

  factory RequestModel.fromJson(Map<String, dynamic> json) {
    return RequestModel(
      requestType: _requestTypeFromString(json['request_type']),
      message: json['message'],
      senderId: json['sender_id'],
      receiverId: json['reciever_id'],
      dataType: _dataTypeFromString(json['data_type']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'request_type': requestType.name,
      'message': message,
      'sender_id': senderId,
      'reciever_id': receiverId,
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
