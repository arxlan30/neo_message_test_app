import 'dart:async';



import 'package:flutter/material.dart';

import 'package:neo_protocol/neo_protocol.dart';

import 'package:neo_messaging_app/services/api_service.dart';

import 'package:neo_messaging_app/transport/neo_transport_service.dart';



/// Shows live AOA USB and server-path status on the connect screen.

class AoaStatusBanner extends StatefulWidget {

  const AoaStatusBanner({super.key});



  @override

  State<AoaStatusBanner> createState() => _AoaStatusBannerState();

}



class _AoaStatusBannerState extends State<AoaStatusBanner> {

  final _service = NeoTransportService();

  TransportState _usbState = TransportState.disconnected;

  bool? _serverOk;

  StreamSubscription<TransportState>? _sub;



  @override

  void initState() {

    super.initState();

    _sub = _service.rawTransport.connectionState.listen((state) {

      if (mounted) setState(() => _usbState = state);

    });

    unawaited(_refresh());

  }



  Future<void> _refresh() async {

    await _service.rawTransport.connect();

    if (!mounted) return;



    final usb = _usbState == TransportState.connected ||

        await ApiService.isUsbLinked();

    bool? server;

    if (usb) {

      server = await ApiService.isConnectionAvailable();

    }



    if (mounted) {

      setState(() {

        _usbState = _service.rawTransport.isConnected

            ? TransportState.connected

            : _usbState;

        _serverOk = server;

      });

    }

  }



  @override

  void dispose() {

    _sub?.cancel();

    super.dispose();

  }



  (Color, String) get _usbDisplay {

    switch (_usbState) {

      case TransportState.connected:

        return (Colors.green.shade700, 'USB/AOA connected');

      case TransportState.connecting:

        return (Colors.orange.shade800, 'USB/AOA connecting…');

      case TransportState.lost:

      case TransportState.failed:

        return (Colors.red.shade700, 'USB/AOA failed');

      case TransportState.disconnected:

        return (Colors.grey.shade700, 'USB/AOA waiting for modem');

    }

  }



  String get _serverDisplay {

    if (_serverOk == null) return 'Server path: checking…';

    if (_serverOk!) return 'Server path: OK (modem → TCP)';

    return 'Server path: not reachable — Start bridge on modem';

  }



  @override

  Widget build(BuildContext context) {

    final (usbColor, usbLabel) = _usbDisplay;

    final serverColor = _serverOk == true

        ? Colors.green.shade700

        : (_serverOk == false ? Colors.red.shade700 : Colors.orange.shade800);



    return Column(

      children: [

        _bannerRow(usbColor, usbLabel),

        const SizedBox(height: 6),

        _bannerRow(serverColor, _serverDisplay),

      ],

    );

  }



  Widget _bannerRow(Color color, String label) {

    return Container(

      width: double.infinity,

      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),

      decoration: BoxDecoration(

        color: color.withOpacity(0.12),

        border: Border.all(color: color.withOpacity(0.4)),

        borderRadius: BorderRadius.circular(6),

      ),

      child: Row(

        children: [

          Icon(Icons.usb, size: 18, color: color),

          const SizedBox(width: 8),

          Expanded(

            child: Text(

              label,

              style: TextStyle(

                fontSize: 12,

                color: color,

                fontWeight: FontWeight.w600,

              ),

            ),

          ),

        ],

      ),

    );

  }

}

