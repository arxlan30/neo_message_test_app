import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:neo_messaging_app/core/connection/aoa/aoa_api_transport.dart';
import 'package:neo_messaging_app/core/connection/connection_session.dart';
import 'package:neo_messaging_app/core/connection/internet/firestore_internet_transport.dart';
import 'package:neo_messaging_app/core/connection/windows/windows_api_transport.dart';
import 'package:neo_messaging_app/models/request_model.dart';
import 'package:neo_messaging_app/services/state_service.dart';

/// Routes API calls to Firestore (direct internet), host HTTP, or AOA gateway.
class ApiService {
  ApiService._();

  static String get _httpBase {
    final ip = StateService.windowsIpAddress?.trim() ?? '';
    return ip.isEmpty ? '' : '$ip:8080';
  }

  static Future<String> sendData({required Map<String, dynamic> body}) {
    if (ConnectionSession.isIosDirectInternet) {
      return FirestoreInternetTransport.sendLogin(body);
    }
    if (ConnectionSession.usesDirectHttp) {
      return WindowsApiTransport.sendLogin(_httpBase, body);
    }
    return AoaApiTransport.sendLogin(body);
  }

  static Future<bool> isConnectionAvailable({String? ipOverride}) async {
    if (ConnectionSession.isIosDirectInternet) {
      return FirestoreInternetTransport.isReachable();
    }
    if (ConnectionSession.usesDirectHttp) {
      final base = ipOverride ?? _httpBase;
      return WindowsApiTransport.isReachable(base);
    }
    return AoaApiTransport.isReachable();
  }

  static Future<bool> isUsbLinked() => AoaApiTransport.isUsbLinked();

  static Future<http.Response> getOrSendChatData({
    required RequestModel body,
  }) {
    if (ConnectionSession.isIosDirectInternet) {
      return FirestoreInternetTransport.chat(body);
    }
    if (ConnectionSession.usesDirectHttp) {
      return WindowsApiTransport.chat(_httpBase, body);
    }
    return AoaApiTransport.chat(body);
  }

  static Future<void> sendFileAndData({
    required RequestModel body,
    required File file,
  }) {
    if (ConnectionSession.isIosDirectInternet) {
      return FirestoreInternetTransport.uploadChat(body, file);
    }
    if (ConnectionSession.usesDirectHttp) {
      return WindowsApiTransport.uploadChat(_httpBase, body, file);
    }
    return AoaApiTransport.uploadChat(body, file);
  }

  static Future<http.Response> receiveData() {
    if (ConnectionSession.isIosDirectInternet) {
      return FirestoreInternetTransport.receive();
    }
    if (ConnectionSession.usesDirectHttp) {
      return WindowsApiTransport.receive(_httpBase);
    }
    return AoaApiTransport.receive();
  }

  static String resolveMediaUrl(String remotePath) {
    final trimmed = remotePath.trim();
    if (ConnectionSession.isIosDirectInternet) {
      return FirestoreInternetTransport.resolveMediaUrl(trimmed);
    }
    if (ConnectionSession.usesDirectHttp) {
      return WindowsApiTransport.mediaUrl(_httpBase, remotePath);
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
