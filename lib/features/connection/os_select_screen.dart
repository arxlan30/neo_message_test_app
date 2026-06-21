import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/constants/app_colors.dart';
import 'package:neo_messaging_app/core/connection/connection_session.dart';
import 'package:neo_messaging_app/core/connection/neo_modem_os.dart';
import 'package:neo_messaging_app/features/connection/aoa_connect_screen.dart';
import 'package:neo_messaging_app/features/connection/windows_connect_screen.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:neo_messaging_app/widgets/snack_bar.dart';

/// First screen on every app launch — pick host OS / modem type.
class OsSelectScreen extends StatefulWidget {
  const OsSelectScreen({super.key});

  @override
  State<OsSelectScreen> createState() => _OsSelectScreenState();
}

class _OsSelectScreenState extends State<OsSelectScreen> {
  @override
  void initState() {
    super.initState();
    ConnectionSession.resetForColdStart();
  }

  Future<void> _onOsSelected(NeoModemOs os) async {
    if (os == NeoModemOs.ios) {
      snackBar('iOS modem support is under development.', 'Coming soon',
          ContentType.help);
      return;
    }

    await ConnectionSession.select(os);

    if (!mounted) return;

    final next = os == NeoModemOs.windows
        ? const WindowsConnectScreen()
        : AoaConnectScreen(hostOs: os);

    StateService.pushReplacement(routeName: next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 243, 243, 243),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              SizedBox(height: 32.h),
              Text(
                'Connect NEO with',
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'Choose the device that provides internet to your NEO phone.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.sp, color: Colors.grey[600]),
              ),
              SizedBox(height: 28.h),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 1.05,
                  children: [
                    _OsTile(
                      icon: Icons.laptop_windows,
                      label: 'Windows',
                      onTap: () => _onOsSelected(NeoModemOs.windows),
                    ),
                    _OsTile(
                      icon: Icons.android,
                      label: 'Android',
                      onTap: () => _onOsSelected(NeoModemOs.android),
                    ),
                    _OsTile(
                      icon: Icons.laptop_mac,
                      label: 'macOS',
                      onTap: () => _onOsSelected(NeoModemOs.macos),
                    ),
                    _OsTile(
                      icon: Icons.phone_iphone,
                      label: 'iOS',
                      onTap: () => _onOsSelected(NeoModemOs.ios),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OsTile extends StatelessWidget {
  const _OsTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 52, color: AppColors.blueShade3),
            const SizedBox(height: 12),
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
