import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/constants/app_colors.dart';
import 'package:neo_messaging_app/core/connection/connection_session.dart';
import 'package:neo_messaging_app/core/connection/ios_connection_mode.dart';
import 'package:neo_messaging_app/core/connection/neo_modem_os.dart';
import 'package:neo_messaging_app/features/connection/connection_flow_app_bar.dart';
import 'package:neo_messaging_app/features/authentication/login_screen.dart';
import 'package:neo_messaging_app/features/connection/windows_connect_screen.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/widgets/snack_bar.dart';
/// After picking iOS — choose USB tether (direct internet) or iPhone modem IP.
class IosConnectOptionsScreen extends ConsumerWidget {
  const IosConnectOptionsScreen({super.key});

  Future<void> _openDirectInternet(BuildContext context) async {
    await ConnectionSession.selectIosMode(IosConnectionMode.usbTetherInternet);
    if (!context.mounted) return;
    StateService.pushReplacement(routeName: LoginPage());
  }

  Future<void> _openModemIp(BuildContext context, WidgetRef ref) async {
    final usb =
        await ref.read(ProviderService.connectionProvider).checkUsbDevices();
    if (!usb) {
      snackBar(
        'Connect your NEO device to your iPhone with USB-C.',
        'Error',
        ContentType.failure,
      );
      return;
    }

    await ConnectionSession.selectIosMode(IosConnectionMode.modemIp);
    if (!context.mounted) return;
    StateService.push(
      routeName: const HostIpConnectScreen(hostOs: NeoModemOs.ios),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 243, 243, 243),
      appBar: const ConnectionFlowAppBar(title: 'iOS'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              SizedBox(height: 32.h),
              const Icon(Icons.phone_iphone,
                  color: AppColors.blueShade3, size: 72),
              SizedBox(height: 16.h),
              Text(
                'Connect with iPhone',
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'Choose how your iPhone provides connectivity to NEO.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.sp, color: Colors.grey[600]),
              ),
              SizedBox(height: 32.h),
              _OptionCard(
                icon: Icons.public,
                title: 'Internet via USB tethering',
                subtitle:
                    'Enable USB tethering on your iPhone. NEO uses that internet directly — login, chat, and media (full URLs).',
                onTap: () => _openDirectInternet(context),
              ),
              SizedBox(height: 16.h),
              _OptionCard(
                icon: Icons.pin,
                title: 'IP address from iPhone',
                subtitle:
                    'Use the connection code from the Neo modem app on your iPhone (same as Windows).',
                onTap: () => _openModemIp(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      elevation: 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, size: 40, color: AppColors.blueShade3),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}
