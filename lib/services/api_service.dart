import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/request_model.dart';

class ApiService {
  ApiService._();

  String windowsIp = 'http://192.168.159.55:8080';

  static Future<String> sendData(
      {required String ipAddress, required Map body}) async {
    final response = await http.post(
      Uri.parse('$ipAddress/send'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    return response.body;
  }

  static Future<http.Response> getOrSendChatData(
      {required String ipAddress, required RequestModel body}) async {
    final response = await http.post(
      Uri.parse('$ipAddress/chat'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body.toJson()),
    );
    return response;
  }

  static Future<http.Response> receiveData({
    required String ipAddress,
  }) async {
    final response = await http.get(Uri.parse('$ipAddress/receive'));
    return response;
  }
}
