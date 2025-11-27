import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';

import '../models/request_model.dart';
import '../widgets/snack_bar.dart';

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

  static Future<bool> isConnectionAvailable(String ipAddress) async {
    try {
      final uri = Uri.parse(ipAddress);
      final socket = await Socket.connect(uri.host, uri.port,
          timeout: Duration(seconds: 2));
      socket.destroy();

      return true;
    } catch (e) {
      log(e.toString());
      return false;
    }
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

  static Future<void> sendFileAndData(
      {required String ipAddress,
      required RequestModel body,
      required File file}) async {
    // try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$ipAddress/uploadChat'),
      );

      final mimeType = getMimeType(file.path)?.split('/');
      final fileMimeType = MediaType(mimeType![0], mimeType[1]);

      // Add the file
      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          contentType: fileMimeType,
        ),
      );

      // Add the JSON data as a part of the multipart request
      request.files.add(
        http.MultipartFile.fromString(
          'data',
          jsonEncode(body.toJson()),
          filename: 'data.json',
          contentType: MediaType('application', 'json'),
        ),
      );
      var response = await request.send();
      log(response.statusCode.toString());
      if(response.statusCode == 500){
        log("error");
        // snackBar("Error occurred try again & check your connection", "Error",
        //     ContentType.failure);
      }
    // } catch (e) {
    //   snackBar("Error occurred try again & check your connection", "Error",
    //       ContentType.failure);
    // }
  }

  static String? getMimeType(String filePath) {
    final ext = filePath.split('.').last.toLowerCase();
    switch (ext) {
      // Images
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'bmp':
        return 'image/bmp';
      case 'webp':
        return 'image/webp';

      // Videos
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'avi':
        return 'video/x-msvideo';
      case 'mkv':
        return 'video/x-matroska';

      // Audio
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'aac':
        return 'audio/aac';
      case 'ogg':
        return 'audio/ogg';

      // Documents
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'xls':
        return 'application/vnd.ms-excel';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'ppt':
        return 'application/vnd.ms-powerpoint';
      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'txt':
        return 'text/plain';
      case 'csv':
        return 'text/csv';
      case 'json':
        return 'application/json';

      // Compressed
      case 'zip':
        return 'application/zip';
      case 'rar':
        return 'application/x-rar-compressed';

      // Fallback
      default:
        return 'application/octet-stream';
    }
  }

  static Future<http.Response> receiveData({
    required String ipAddress,
  }) async {
    final response = await http.get(Uri.parse('$ipAddress/receive'));
    return response;
  }
}
