import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:neo_messaging_app/gateway/neo_communication_gateway.dart';
import 'package:neo_messaging_app/models/request_model.dart';
import 'package:neo_protocol/neo_protocol.dart';

/// AOA USB → modem bridge → Neo server.
class AoaApiTransport {
  AoaApiTransport._();

  static final _gateway = NeoCommunicationGateway.instance;

  static Future<String> sendLogin(Map<String, dynamic> body) =>
      _gateway.sendLogin(body);

  static Future<bool> isReachable() => _gateway.isReachable();

  static Future<bool> isUsbLinked() => _gateway.isUsbLinked();

  static Future<http.Response> chat(RequestModel body) => _gateway.chat(body);

  static Future<void> uploadChat(RequestModel body, File file) =>
      _gateway.uploadChat(body, file);

  static Future<http.Response> receive() async {
    await _gateway.ensureConnected();
    final id = _gateway.client.nextId();
    final response = await _gateway.client.request(
      GatewayEnvelope(
        id: id,
        path: GatewayPaths.receive,
        method: 'GET',
      ),
    );
    return http.Response(response.textBody ?? '', response.statusCode ?? 200);
  }
}
