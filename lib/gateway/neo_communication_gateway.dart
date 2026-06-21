import 'dart:async';

import 'dart:convert';

import 'dart:io';



import 'package:http/http.dart' as http;

import 'package:neo_protocol/neo_protocol.dart';

import 'package:path_provider/path_provider.dart';

import 'package:path/path.dart' as p;



import '../models/request_model.dart';

import '../transport/neo_transport_service.dart';



/// Application networking over AOA.

///

/// Flutter UI and ViewModels call [ApiService], which delegates here.

/// Payloads use the same REST paths as the legacy IP server (`/send`, `/chat`,

/// …) but travel as [GatewayEnvelope] JSON inside Neo frames over USB, through

/// the modem bridge, then HTTP to your Neo server (same `/send`, `/chat` routes).

class NeoCommunicationGateway {

  NeoCommunicationGateway._();



  static NeoCommunicationGateway? _instance;

  static NeoCommunicationGateway get instance =>

      _instance ??= NeoCommunicationGateway._();



  GatewayClient? _client;

  final Map<String, String> _mediaCache = {};



  GatewayClient get client {

    _client ??= GatewayClient(NeoTransportService().framedTransport);

    return _client!;

  }



  Future<void> ensureConnected() async {

    if (client.isConnected) return;

    await NeoTransportService().rawTransport.waitUntilConnected();

  }



  /// True when USB AOA link responds to ping (modem local only).

  Future<bool> isUsbLinked() async {

    try {

      if (!client.isConnected) {

        await NeoTransportService().rawTransport.waitUntilConnected(

          timeout: const Duration(seconds: 10),

        );

      }

      return await client.ping();

    } catch (_) {

      return false;

    }

  }



  /// True when NEO → modem → Neo server round-trip succeeds.

  Future<bool> isReachable() async {

    try {

      await ensureConnected();

      return await client.probeServer();

    } catch (_) {

      return false;

    }

  }



  Future<String> sendLogin(Map<String, dynamic> body) async {

    await ensureConnected();

    final id = client.nextId();

    final response = await client.request(

      GatewayEnvelope(

        id: id,

        path: GatewayPaths.send,

        method: 'POST',

        jsonBody: body,

      ),

    );

    if (response.error != null) throw StateError(response.error!);

    return response.textBody ?? 'false';

  }



  Future<http.Response> chat(RequestModel body) async {

    await ensureConnected();

    final id = client.nextId();

    final response = await client.request(

      GatewayEnvelope(

        id: id,

        path: GatewayPaths.chat,

        method: 'POST',

        jsonBody: body.toJson(),

      ),

    );

    if (response.error != null) {

      return http.Response('false', response.statusCode ?? 500);

    }

    return http.Response(

      response.textBody ?? 'false',

      response.statusCode ?? 200,

    );

  }



  Future<void> uploadChat(RequestModel body, File file) async {

    await ensureConnected();

    final id = client.nextId();

    final bytes = await file.readAsBytes();

    final response = await client.request(

      GatewayEnvelope(

        id: id,

        path: GatewayPaths.uploadChat,

        method: 'POST',

        jsonBody: {

          'data': body.toJson(),

          'fileName': p.basename(file.path),

          'mimeType': _mimeType(file.path),

          'fileBase64': base64Encode(bytes),

        },

      ),

    );

    if (response.error != null) {

      throw StateError(response.error!);

    }

    if ((response.statusCode ?? 200) >= 500) {

      throw StateError('Upload failed: ${response.statusCode}');

    }

  }



  Future<String> resolveMediaUrl(String remotePath) async {

    final trimmed = remotePath.trim();

    if (trimmed.isEmpty) return trimmed;



    if (_mediaCache.containsKey(trimmed)) {

      return _mediaCache[trimmed]!;

    }



    if (trimmed.startsWith('file://') || File(trimmed).existsSync()) {

      return trimmed;

    }



    await ensureConnected();

    final id = client.nextId();

    final response = await client.request(

      GatewayEnvelope(

        id: id,

        path: GatewayPaths.media,

        method: 'GET',

        jsonBody: {'url': trimmed},

      ),

    );



    if (response.base64Body == null) {

      throw StateError('Media fetch failed for $trimmed');

    }



    final bytes = base64Decode(response.base64Body!);

    final dir = await getTemporaryDirectory();

    final safeName = trimmed.replaceAll(RegExp(r'[^\w\.\-]+'), '_');

    final file = File(p.join(dir.path, 'neo_media_$safeName'));

    await file.writeAsBytes(bytes);

    final uri = Uri.file(file.path).toString();

    _mediaCache[trimmed] = uri;

    return uri;

  }



  static String mediaReference(String remotePath) => 'neo-media://$remotePath';



  static bool isNeoMediaReference(String url) => url.startsWith('neo-media://');



  static String remotePathFromReference(String url) =>

      url.replaceFirst('neo-media://', '');



  String? _mimeType(String filePath) {

    final ext = filePath.split('.').last.toLowerCase();

    switch (ext) {

      case 'jpg':

      case 'jpeg':

        return 'image/jpeg';

      case 'png':

        return 'image/png';

      case 'mp4':

        return 'video/mp4';

      case 'mp3':

        return 'audio/mpeg';

      case 'pdf':

        return 'application/pdf';

      default:

        return 'application/octet-stream';

    }

  }

}

