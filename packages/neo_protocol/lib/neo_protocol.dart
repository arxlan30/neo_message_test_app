/// Shared Neo One AOA transport, framing, and gateway abstractions.
library neo_protocol;

export 'src/constants/aoa_identity.dart';
export 'src/framing/frame_codec.dart';
export 'src/framing/frame_types.dart';
export 'src/framing/neo_frame.dart';
export 'src/gateway/gateway_client.dart';
export 'src/gateway/gateway_envelope.dart';
export 'src/gateway/http_upstream_bridge.dart';
export 'src/gateway/modem_bridge.dart';
export 'src/gateway/tcp_upstream_bridge.dart';
export 'src/gateway/upstream_bridge.dart';
export 'src/transport/framed_transport.dart';
export 'src/transport/in_memory_transport.dart';
export 'src/transport/transport.dart';
export 'src/transport/transport_connection.dart';
export 'src/transport/transport_state.dart';
