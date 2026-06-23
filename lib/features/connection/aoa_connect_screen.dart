import 'dart:async';

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/constants/app_colors.dart';
import 'package:neo_messaging_app/core/connection/neo_modem_os.dart';
import 'package:neo_messaging_app/features/connection/connection_flow_app_bar.dart';
import 'package:neo_messaging_app/features/aoa/aoa_test_screen.dart';
import 'package:neo_messaging_app/features/authentication/login_screen.dart';
import 'package:neo_messaging_app/services/api_service.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/transport/neo_transport_service.dart';
import 'package:neo_protocol/neo_protocol.dart';
import 'package:neo_messaging_app/widgets/aoa_status_banner.dart';
import 'package:neo_messaging_app/widgets/buttons.dart';
import 'package:neo_messaging_app/widgets/snack_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Android / macOS USB OTG modem — AOA bridge flow.
class AoaConnectScreen extends ConsumerStatefulWidget {
  const AoaConnectScreen({super.key, required this.hostOs});

  final NeoModemOs hostOs;

  @override
  ConsumerState<AoaConnectScreen> createState() => _AoaConnectScreenState();
}

class _AoaConnectScreenState extends ConsumerState<AoaConnectScreen> {
  bool loading = false;

  String get _hostLabel =>
      widget.hostOs == NeoModemOs.macos ? 'macOS' : 'Android';

  @override
  void initState() {
    super.initState();
    unawaited(NeoTransportService().rawTransport.connect());
    _tryAutoConnect();
  }

  Future<bool> _verifyPath() async {
    await NeoTransportService().rawTransport.waitUntilConnected(
      timeout: const Duration(seconds: 15),
    );

    if (!await ApiService.isUsbLinked()) {
      snackBar(
        'USB/AOA not linked. Plug NEO into the $_hostLabel modem phone and grant USB permission.',
        'Error',
        ContentType.failure,
      );
      return false;
    }

    if (!await ApiService.isConnectionAvailable()) {
      snackBar(
        'USB is up but server path failed. On the modem: Neo frame protocol ON, Start bridge, and confirm server/run.bat is running.',
        'Error',
        ContentType.failure,
      );
      return false;
    }

    return true;
  }

  Future<void> _tryAutoConnect() async {
    loading = true;
    if (mounted) setState(() {});

    try {
      if (!await _verifyPath()) return;

      final prefs = await SharedPreferences.getInstance();
      final neoId = prefs.getString('neo_id') ?? '';
      final pin = prefs.getString('pin') ?? '';

      if (!mounted) return;
      if (neoId.isNotEmpty) {
        context.read(ProviderService.loginProvider).login(neo_id: neoId, pin: pin);
      } else {
        StateService.pushReplacement(routeName: LoginPage());
      }
    } catch (_) {
      // Manual connect.
    } finally {
      loading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _connect() async {
    showDialog(
      context: StateService.context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final ok = await _verifyPath();
      StateService.pop();
      if (!ok) return;

      final prefs = await SharedPreferences.getInstance();
      final neoId = prefs.getString('neo_id') ?? '';
      final pin = prefs.getString('pin') ?? '';

      if (!mounted) return;
      if (neoId.isNotEmpty) {
        context.read(ProviderService.loginProvider).login(neo_id: neoId, pin: pin);
      } else {
        StateService.pushReplacement(routeName: LoginPage());
      }
    } catch (e) {
      StateService.pop();
      final hint = e is TimeoutException
          ? 'Timed out waiting for USB.'
          : '$e';
      snackBar('Connection failed: $hint', 'Error', ContentType.failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 243, 243, 243),
      appBar: ConnectionFlowAppBar(title: _hostLabel),
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        SizedBox(height: 40.h),
                        Icon(
                          widget.hostOs == NeoModemOs.macos
                              ? Icons.laptop_mac
                              : Icons.android,
                          color: AppColors.blueShade3,
                          size: 140,
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          'Connect NEO to your $_hostLabel phone',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          'Use a USB-C cable (OTG on the $_hostLabel phone). '
                          'Open the Neo modem app, start the bridge, then tap Connect below.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                        SizedBox(height: 20.h),
                        const AoaStatusBanner(),
                        SizedBox(height: 24.h),
                        MyButtonForAuth(onTap: _connect, text: 'Connect'),
                        TextButton(
                          onPressed: () {
                            StateService.push(routeName: const AoaTestScreen());
                          },
                          child: const Text('AOA test / debug'),
                        ),
                        SizedBox(height: 80.h),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
