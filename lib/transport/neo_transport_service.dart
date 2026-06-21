import 'package:neo_protocol/neo_protocol.dart';

import 'aoa_accessory_transport.dart';

/// Central access point for NEO device communication over AOA.
class NeoTransportService {
  NeoTransportService._();

  static NeoTransportService? _instance;

  factory NeoTransportService() => _instance ??= NeoTransportService._();

  Transport? _rawTransport;
  FramedTransport? _framedTransport;
  GatewayClient? _gatewayClient;

  Transport get rawTransport => _rawTransport ??= AoaAccessoryTransport();

  FramedTransport get framedTransport =>
      _framedTransport ??= FramedTransport(rawTransport);

  GatewayClient get gateway =>
      _gatewayClient ??= GatewayClient(framedTransport);

  void configure({
    Transport? rawTransport,
    FramedTransport? framedTransport,
    GatewayClient? gatewayClient,
  }) {
    _rawTransport = rawTransport;
    _framedTransport = framedTransport;
    _gatewayClient = gatewayClient;
  }

  Future<void> dispose() async {
    await _gatewayClient?.dispose();
    _gatewayClient = null;
    _framedTransport = null;
    _rawTransport = null;
  }
}
