import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/constants/app_colors.dart';
import 'package:neo_messaging_app/core/connection/connection_session.dart';
import 'package:neo_messaging_app/core/connection/neo_modem_os.dart';
import 'package:neo_messaging_app/features/connection/connection_flow_app_bar.dart';
import 'package:neo_messaging_app/features/authentication/login_screen.dart';
import 'package:neo_messaging_app/services/api_service.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/widgets/auth_text_field.dart';
import 'package:neo_messaging_app/widgets/buttons.dart';
import 'package:neo_messaging_app/widgets/snack_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Host USB + IP / connection-code flow (Windows laptop or iPhone modem app).
class HostIpConnectScreen extends ConsumerStatefulWidget {
  const HostIpConnectScreen({super.key, this.hostOs = NeoModemOs.windows});

  final NeoModemOs hostOs;

  @override
  ConsumerState<HostIpConnectScreen> createState() =>
      _HostIpConnectScreenState();
}

/// Windows laptop USB — IP / connection-code flow (original implementation).
class WindowsConnectScreen extends HostIpConnectScreen {
  const WindowsConnectScreen({super.key}) : super(hostOs: NeoModemOs.windows);
}

class _HostIpConnectScreenState extends ConsumerState<HostIpConnectScreen> {
  bool loading = false;

  bool get _isIos => widget.hostOs == NeoModemOs.ios;

  IconData get _hostIcon =>
      _isIos ? Icons.phone_iphone : Icons.laptop_windows;

  String get _title => _isIos
      ? 'Connect NEO to your iPhone'
      : 'Connect NEO to your Windows laptop';

  String get _subtitle => _isIos
      ? 'Use a USB-C cable between NEO and your iPhone running the Neo modem app.'
      : 'Use a USB-C cable between NEO and the Windows laptop running the Neo modem app.';

  String get _codeHint => _isIos
      ? 'Enter the code shown on your iPhone Neo modem app.'
      : 'Enter the code shown on your Windows Neo modem app.';

  String get _connectError => _isIos
      ? 'Wrong connection code or iPhone modem app not running.'
      : 'Wrong connection code or Windows app not running.';

  @override
  void initState() {
    super.initState();
    _tryAutoConnect();
  }

  Future<void> _tryAutoConnect() async {
    loading = true;
    if (mounted) setState(() {});

    final prefs = await SharedPreferences.getInstance();
    final connectCode = prefs.getString('conectCode') ?? '';
    if (connectCode.isEmpty) {
      loading = false;
      if (mounted) setState(() {});
      return;
    }

    StateService.windowsIpAddress = 'http://$connectCode';
    StateService.windowsIpAddress2 = 'http://10.235.$connectCode';

    try {
      final usb =
          await ref.read(ProviderService.connectionProvider).checkUsbDevices();
      if (!usb) {
        snackBar(ConnectionSession.hostUsbErrorMessage, 'Error',
            ContentType.failure);
        return;
      }

      var ok = await ApiService.isConnectionAvailable();
      if (!ok) {
        ok = await ApiService.isConnectionAvailable(
          ipOverride: '${StateService.windowsIpAddress2}:8080',
        );
        if (ok) {
          StateService.windowsIpAddress = StateService.windowsIpAddress2;
        }
      }

      if (!ok) return;

      final neoId = prefs.getString('neo_id') ?? '';
      final pin = prefs.getString('pin') ?? '';
      if (!mounted) return;

      if (neoId.isNotEmpty) {
        context
            .read(ProviderService.loginProvider)
            .login(neo_id: neoId, pin: pin);
      } else {
        StateService.pushReplacement(routeName: LoginPage());
      }
    } catch (_) {
      // Stay on screen for manual connect.
    } finally {
      loading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _connect() async {
    final viewModel = ref.read(ProviderService.connectionProvider);
    showDialog(
      context: StateService.context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    StateService.windowsIpAddress =
        'http://${viewModel.textController.text.trim()}';
    StateService.windowsIpAddress2 =
        'http://10.235.${viewModel.textController.text.trim()}';

    try {
      final usb = await viewModel.checkUsbDevices();
      if (!usb) {
        StateService.pop();
        snackBar(ConnectionSession.hostUsbErrorMessage, 'Error',
            ContentType.failure);
        return;
      }

      var ok = await ApiService.isConnectionAvailable();
      if (!ok) {
        ok = await ApiService.isConnectionAvailable(
          ipOverride: '${StateService.windowsIpAddress2}:8080',
        );
        if (ok) {
          StateService.windowsIpAddress = StateService.windowsIpAddress2;
        }
      }

      if (!ok) {
        StateService.pop();
        snackBar(_connectError, 'Error', ContentType.failure);
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'conectCode', viewModel.textController.text.trim());
      final neoId = prefs.getString('neo_id') ?? '';
      final pin = prefs.getString('pin') ?? '';

      StateService.pop();
      if (!mounted) return;

      if (neoId.isNotEmpty) {
        context
            .read(ProviderService.loginProvider)
            .login(neo_id: neoId, pin: pin);
      } else {
        StateService.pushReplacement(routeName: LoginPage());
      }
    } catch (_) {
      StateService.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = ref.watch(ProviderService.connectionProvider);

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 243, 243, 243),
      appBar: ConnectionFlowAppBar(title: _isIos ? 'iPhone' : 'Windows'),
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        SizedBox(height: 40.h),
                        Icon(_hostIcon,
                            color: AppColors.blueShade3, size: 140),
                        SizedBox(height: 16.h),
                        Text(
                          _title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          _subtitle,
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                        SizedBox(height: 20.h),
                        MyTextField(
                          controller: viewModel.textController,
                          hintText: 'Code',
                          obscureText: false,
                        ),
                        Text(
                          _codeHint,
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(color: Colors.grey[700], fontSize: 12),
                        ),
                        SizedBox(height: 16.h),
                        MyButtonForAuth(onTap: _connect, text: 'Connect'),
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
