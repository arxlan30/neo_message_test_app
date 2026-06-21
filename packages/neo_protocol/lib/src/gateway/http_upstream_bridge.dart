import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'gateway_envelope.dart';

/// Forwards [GatewayEnvelope] requests to the production Neo HTTP API.
///
/// Maps the same routes the NEO app used before AOA (`/send`, `/chat`, …)
/// to `baseUrl + path` over the modem's internet connection.
class HttpUpstreamBridge {
  HttpUpstreamBridge({required String baseUrl}) {
    _base = baseUrl.trim();
    if (_base.endsWith('/')) {
      _base = _base.substring(0, _base.length - 1);
    }
  }

  late final String _base;

  /// Called with JSON response envelope bytes to send back to NEO over AOA.
  void Function(Uint8List payload)? onPayloadFromUpstream;

  Future<void> connectUpstream() async {
    // Stateless HTTP — nothing to open. Reachability is checked per request.
  }

  Future<void> disconnectUpstream() async {}

  Future<bool> isUpstreamReachable() async {
    try {
      final uri = Uri.parse('$_base/receive');
      final response = await http.get(uri).timeout(const Duration(seconds: 5));
      return response.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  Future<void> onPayloadFromNeo(Uint8List payload) async {
    final request = GatewayEnvelope.tryDecode(payload);
    if (request == null || request.isResponse) return;

    try {
      final response = await _execute(request);
      onPayloadFromUpstream?.call(response.toBytes());
    } catch (error) {
      final err = GatewayEnvelope(
        id: request.id,
        path: request.path,
        method: request.method,
        statusCode: 502,
        textBody: 'false',
        error: error.toString(),
      );
      onPayloadFromUpstream?.call(err.toBytes());
    }
  }

  Future<GatewayEnvelope> _execute(GatewayEnvelope request) async {
    if (request.path == GatewayPaths.health) {
      final ok = await isUpstreamReachable();
      return GatewayEnvelope(
        id: request.id,
        path: request.path,
        method: request.method,
        statusCode: ok ? 200 : 503,
        textBody: ok ? 'ok' : 'unreachable',
      );
    }

    if (request.path == GatewayPaths.uploadChat) {
      return _uploadChat(request);
    }

    if (request.path == GatewayPaths.media) {
      return _fetchMedia(request);
    }

    final uri = Uri.parse('$_base${request.path}');
    final method = request.method.toUpperCase();

    late http.Response httpResponse;
    if (method == 'GET') {
      httpResponse = await http.get(uri).timeout(const Duration(seconds: 30));
    } else {
      final body = request.jsonBody != null ? jsonEncode(request.jsonBody) : null;
      httpResponse = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(const Duration(seconds: 30));
    }

    return GatewayEnvelope(
      id: request.id,
      path: request.path,
      method: request.method,
      statusCode: httpResponse.statusCode,
      textBody: httpResponse.body,
    );
  }

  Future<GatewayEnvelope> _uploadChat(GatewayEnvelope request) async {
    final json = request.jsonBody;
    if (json == null) {
      return GatewayEnvelope(
        id: request.id,
        path: request.path,
        method: request.method,
        statusCode: 400,
        error: 'missing upload body',
      );
    }

    final fileBase64 = json['fileBase64'] as String?;
    final fileName = json['fileName'] as String? ?? 'upload.bin';
    final mimeType = json['mimeType'] as String? ?? 'application/octet-stream';
    final data = json['data'];

    if (fileBase64 == null) {
      return GatewayEnvelope(
        id: request.id,
        path: request.path,
        method: request.method,
        statusCode: 400,
        error: 'missing fileBase64',
      );
    }

    final parts = mimeType.split('/');
    final multipart = http.MultipartRequest(
      'POST',
      Uri.parse('$_base${GatewayPaths.uploadChat}'),
    );

    final fileBytes = base64Decode(fileBase64);
    multipart.files.add(
      http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
        contentType: MediaType(parts[0], parts.length > 1 ? parts[1] : 'octet-stream'),
      ),
    );

    multipart.files.add(
      http.MultipartFile.fromString(
        'data',
        jsonEncode(data),
        filename: 'data.json',
        contentType: MediaType('application', 'json'),
      ),
    );

    final streamed = await multipart.send().timeout(const Duration(seconds: 60));
    final httpResponse = await http.Response.fromStream(streamed);

    return GatewayEnvelope(
      id: request.id,
      path: request.path,
      method: request.method,
      statusCode: httpResponse.statusCode,
      textBody: httpResponse.body,
    );
  }

  Future<GatewayEnvelope> _fetchMedia(GatewayEnvelope request) async {
    final url = request.jsonBody?['url'] as String? ?? '';
    final uri = Uri.parse('$_base${GatewayPaths.media}').replace(
      queryParameters: {'url': url},
    );

    final httpResponse = await http.get(uri).timeout(const Duration(seconds: 30));

    if (httpResponse.statusCode >= 400) {
      return GatewayEnvelope(
        id: request.id,
        path: request.path,
        method: request.method,
        statusCode: httpResponse.statusCode,
        error: 'media fetch failed',
      );
    }

    return GatewayEnvelope(
      id: request.id,
      path: request.path,
      method: request.method,
      statusCode: httpResponse.statusCode,
      base64Body: base64Encode(httpResponse.bodyBytes),
    );
  }

  Future<void> dispose() async {
    onPayloadFromUpstream = null;
  }
}
