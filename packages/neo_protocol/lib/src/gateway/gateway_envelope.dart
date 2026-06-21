import 'dart:convert';
import 'dart:typed_data';

/// Application-level message carried inside [FrameType.data] payloads.
///
/// The modem forwards the JSON-encoded envelope upstream over HTTP to the
/// Neo server (`/send`, `/chat`, …) or raw TCP in dev POC mode.
class GatewayEnvelope {
  GatewayEnvelope({
    required this.id,
    required this.path,
    required this.method,
    this.headers = const {},
    this.jsonBody,
    this.statusCode,
    this.textBody,
    this.base64Body,
    this.error,
  });

  final String id;
  final String path;
  final String method;
  final Map<String, String> headers;
  final Map<String, dynamic>? jsonBody;
  final int? statusCode;
  final String? textBody;
  final String? base64Body;
  final String? error;

  bool get isResponse => statusCode != null || error != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'path': path,
        'method': method,
        'headers': headers,
        if (jsonBody != null) 'jsonBody': jsonBody,
        if (statusCode != null) 'statusCode': statusCode,
        if (textBody != null) 'textBody': textBody,
        if (base64Body != null) 'base64Body': base64Body,
        if (error != null) 'error': error,
      };

  factory GatewayEnvelope.fromJson(Map<String, dynamic> json) {
    return GatewayEnvelope(
      id: json['id'] as String,
      path: json['path'] as String,
      method: json['method'] as String? ?? 'POST',
      headers: (json['headers'] as Map?)?.map(
            (k, v) => MapEntry(k.toString(), v.toString()),
          ) ??
          const {},
      jsonBody: json['jsonBody'] as Map<String, dynamic>?,
      statusCode: json['statusCode'] as int?,
      textBody: json['textBody'] as String?,
      base64Body: json['base64Body'] as String?,
      error: json['error'] as String?,
    );
  }

  Uint8List toBytes() => Uint8List.fromList(utf8.encode(jsonEncode(toJson())));

  static GatewayEnvelope? tryDecode(Uint8List bytes) {
    try {
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      return GatewayEnvelope.fromJson(json);
    } catch (_) {
      return null;
    }
  }
}

/// Known gateway paths — aligned with legacy IP server routes for migration.
abstract class GatewayPaths {
  static const send = '/send';
  static const chat = '/chat';
  static const uploadChat = '/uploadChat';
  static const media = '/media';
  static const receive = '/receive';

  /// End-to-end probe: NEO → modem → server → back.
  static const health = '/health';
}
