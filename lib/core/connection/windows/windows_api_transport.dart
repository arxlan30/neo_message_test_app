import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:neo_messaging_app/models/request_model.dart';
import 'package:neo_messaging_app/services/api_service.dart';

/// Direct HTTP to the Windows laptop IP (legacy USB tethering flow).
class WindowsApiTransport {
  WindowsApiTransport._();

  static Future<String> sendLogin(String baseUrl, Map<String, dynamic> body) async {
    final response = await http.post(
      Uri.parse('$baseUrl/send'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    return response.body;
  }

  static Future<bool> isReachable(String baseUrl) async {
    try {
      final uri = Uri.parse(baseUrl);
      final socket = await Socket.connect(
        uri.host,
        uri.port,
        timeout: const Duration(seconds: 4),
      );
      socket.destroy();
      return true;
    } catch (e) {
      log(e.toString());
      return false;
    }
  }

  static Future<http.Response> chat(String baseUrl, RequestModel body) async {
    return http.post(
      Uri.parse('$baseUrl/chat'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body.toJson()),
    );
  }

  static Future<void> uploadChat(
    String baseUrl,
    RequestModel body,
    File file,
  ) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/uploadChat'));
    final mimeType = ApiService.getMimeType(file.path)?.split('/');
    final fileMimeType = MediaType(mimeType![0], mimeType[1]);

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        file.path,
        contentType: fileMimeType,
      ),
    );
    request.files.add(
      http.MultipartFile.fromString(
        'data',
        jsonEncode(body.toJson()),
        filename: 'data.json',
        contentType: MediaType('application', 'json'),
      ),
    );
    final response = await request.send();
    log('uploadChat ${response.statusCode}');
  }

  static Future<http.Response> receive(String baseUrl) async {
    return http.get(Uri.parse('$baseUrl/receive'));
  }

  static String mediaUrl(String baseUrl, String remotePath) {
    final trimmed = remotePath.trim();
    if (trimmed.startsWith('http')) return trimmed;
    return '$baseUrl/media?url=${Uri.encodeComponent(trimmed)}';
  }
}
