import 'package:neo_messaging_app/core/connection/connection_session.dart';
import 'package:neo_messaging_app/gateway/neo_communication_gateway.dart';
import 'package:neo_messaging_app/services/api_service.dart';
import 'package:http/http.dart' as http;

/// Resolves media URLs for chat widgets.
class MediaUrlService {
  MediaUrlService._();

  static final _gateway = NeoCommunicationGateway.instance;

  static String reference(String remotePath) {
    if (ConnectionSession.isIosDirectInternet) {
      final trimmed = remotePath.trim();
      if (trimmed.startsWith('http')) return trimmed;
      return ApiService.resolveMediaUrl(remotePath);
    }
    if (ConnectionSession.usesDirectHttp) {
      return ApiService.resolveMediaUrl(remotePath);
    }
    return NeoCommunicationGateway.mediaReference(remotePath);
  }

  static bool needsResolve(String url) {
    if (ConnectionSession.isIosDirectInternet) {
      return !url.startsWith('http') && !url.startsWith('file://');
    }
    if (ConnectionSession.usesDirectHttp) {
      return !url.startsWith('http') && !url.startsWith('file://');
    }
    return NeoCommunicationGateway.isNeoMediaReference(url) ||
        (!url.startsWith('http') && !url.startsWith('file://'));
  }

  static Future<String> resolve(String urlOrPath) async {
    if (urlOrPath.startsWith('file://')) return urlOrPath;

    if (ConnectionSession.isIosDirectInternet) {
      if (urlOrPath.startsWith('http')) return urlOrPath;
      return ApiService.resolveMediaUrl(urlOrPath);
    }

    if (ConnectionSession.usesDirectHttp) {
      if (urlOrPath.startsWith('http')) return urlOrPath;
      final url = ApiService.resolveMediaUrl(urlOrPath);
      return url;
    }

    if (NeoCommunicationGateway.isNeoMediaReference(urlOrPath)) {
      return _gateway.resolveMediaUrl(
        NeoCommunicationGateway.remotePathFromReference(urlOrPath),
      );
    }
    return _gateway.resolveMediaUrl(urlOrPath);
  }

  /// Fetch media bytes over device internet (full URL).
  static Future<List<int>> fetchBytes(String url) async {
    final response = await http.get(Uri.parse(url));
    return response.bodyBytes;
  }
}
