import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:neo_messaging_app/core/connection/aoa/aoa_api_transport.dart';
import 'package:neo_messaging_app/core/connection/connection_session.dart';
import 'package:neo_messaging_app/core/connection/windows/windows_api_transport.dart';
import 'package:neo_messaging_app/models/request_model.dart';
import 'package:neo_messaging_app/services/state_service.dart';

/// Routes API calls to Windows IP transport or AOA gateway based on [ConnectionSession].
class ApiService {
  ApiService._();

  static String get _windowsBase {
    final ip = StateService.windowsIpAddress?.trim() ?? '';
    return ip.isEmpty ? '' : '$ip:8080';
  }

  static Future<String> sendData({required Map<String, dynamic> body}) {
    if (ConnectionSession.isWindows) {
      return WindowsApiTransport.sendLogin(_windowsBase, body);
    }
    return AoaApiTransport.sendLogin(body);
  }

  static Future<bool> isConnectionAvailable({String? ipOverride}) {
    if (ConnectionSession.isWindows) {
      final base = ipOverride ?? _windowsBase;
      return WindowsApiTransport.isReachable(base);
    }
    return AoaApiTransport.isReachable();
  }

  static Future<bool> isUsbLinked() => AoaApiTransport.isUsbLinked();

  static Future<http.Response> getOrSendChatData({
    required RequestModel body,
  }) {
    if (ConnectionSession.isWindows) {
      return WindowsApiTransport.chat(_windowsBase, body);
    }
    return AoaApiTransport.chat(body);
  }

  static Future<void> sendFileAndData({
    required RequestModel body,
    required File file,
  }) {
    if (ConnectionSession.isWindows) {
      return WindowsApiTransport.uploadChat(_windowsBase, body, file);
    }
    return AoaApiTransport.uploadChat(body, file);
  }

  static Future<http.Response> receiveData() {
    if (ConnectionSession.isWindows) {
      return WindowsApiTransport.receive(_windowsBase);
    }
    return AoaApiTransport.receive();
  }

  static String resolveMediaUrl(String remotePath) {
    if (ConnectionSession.isWindows) {
      return WindowsApiTransport.mediaUrl(_windowsBase, remotePath);
    }
    return remotePath;
  }

  static String? getMimeType(String filePath) {
    final ext = filePath.split('.').last.toLowerCase();
    switch (ext) {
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
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'avi':
        return 'video/x-msvideo';
      case 'mkv':
        return 'video/x-matroska';
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'aac':
        return 'audio/aac';
      case 'ogg':
        return 'audio/ogg';
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'txt':
        return 'text/plain';
      case 'json':
        return 'application/json';
      case 'zip':
        return 'application/zip';
      default:
        return 'application/octet-stream';
    }
  }
}
