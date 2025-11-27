import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/features/authentication/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_colors.dart';
import '../../services/api_service.dart';
import '../../services/provider_service.dart';
import '../../services/state_service.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/buttons.dart';
import '../../widgets/snack_bar.dart';

class ConnectScreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends ConsumerState<ConnectScreen> {
  @override
  void initState() {
    checkCode();
    super.initState();
  }

  bool loading = false;

  Future<void> checkCode() async {
    loading = true;
    setState(() {});

    final SharedPreferences prefs = await SharedPreferences.getInstance();

    String conectCode = prefs.getString('conectCode') ?? '';
    StateService.windowsIpAddress = "http://192.168.${conectCode}";
    StateService.windowsIpAddress2 = "http://10.13.${conectCode}";
    try {
      bool usbCheck =
          await ref.read(ProviderService.connectionProvider).checkUsbDevices();

      if (usbCheck) {
        final response = await ApiService.isConnectionAvailable(
          '${StateService.windowsIpAddress!.trim()}:8080',
        );
        if (response == false) {
          print("eeee===");
          final response = await ApiService.isConnectionAvailable(
            'http://10.13.${conectCode}:8080',
          );
          print(response);
          if (response) {
            StateService.windowsIpAddress =
                StateService.windowsIpAddress2 = "http://10.13.${conectCode}";

            String neo_id = prefs.getString('neo_id') ?? '';
            String pin = prefs.getString('pin') ?? '';

            if (neo_id.isNotEmpty) {
              context
                  .read(ProviderService.loginProvider)
                  .login(neo_id: neo_id, pin: pin);
            } else {
              StateService.pushReplacement(routeName: LoginPage());
            }
          } else {
            loading = false;
            setState(() {});
          }
        } else {
          print(response);
          if (response) {
            String neo_id = prefs.getString('neo_id') ?? '';
            String pin = prefs.getString('pin') ?? '';

            if (neo_id.isNotEmpty) {
              context
                  .read(ProviderService.loginProvider)
                  .login(neo_id: neo_id, pin: pin);
            } else {
              StateService.pushReplacement(routeName: LoginPage());
            }
          } else {
            loading = false;
            setState(() {});
          }
        }
      } else {
        loading = false;
        setState(() {});

        snackBar("Connect your NEO device with windows app", "Error",
            ContentType.failure);
      }
    } catch (e) {
      loading = false;
      setState(() {});
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final viewModel = ref.watch(ProviderService.connectionProvider);

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 243, 243, 243),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: loading
            ? Center(child: CircularProgressIndicator())
            : Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(height: 50.h),
                        //logo
                        const Icon(
                          Icons.usb_sharp,
                          color: AppColors.blueShade3,
                          size: 160,
                        ),
                        SizedBox(height: 5.h),
                        //welcome back you been missed

                        Text(
                          'Please connect your NEO device to your Windows laptop',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 18,
                              fontWeight: FontWeight.w600),
                        ),
                        SizedBox(height: 20.h),

                        //username
                        MyTextField(
                          controller: viewModel.textController,
                          hintText: 'Code',
                          obscureText: false,
                        ),
                        Text(
                          'Enter the code shown on your NEO Windows app.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 12,
                              fontWeight: FontWeight.normal),
                        ),

                        SizedBox(height: 10.h),
                        //password

                        //sign in button
                        MyButtonForAuth(
                          onTap: () async {
                            showDialog(
                                context: StateService.context,
                                builder: (context) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                });
                            StateService.windowsIpAddress =
                                "http://192.168.${viewModel.textController.text}";
                            try {
                              bool usbCheck = await viewModel.checkUsbDevices();

                              if (usbCheck) {
                                final response =
                                    await ApiService.isConnectionAvailable(
                                  '${StateService.windowsIpAddress!.trim()}:8080',
                                );
                                print("response");
                                print(response);
                                if (response == false) {
                                  print("eeee===");
                                  final response =
                                      await ApiService.isConnectionAvailable(
                                    'http://10.13.${viewModel.textController.text}:8080',
                                  );
                                  print("response2");
                                  print(response);
                                  if (response) {
                                    StateService.windowsIpAddress = StateService
                                            .windowsIpAddress2 =
                                        "http://10.13.${viewModel.textController.text}";

                                    final SharedPreferences prefs =
                                        await SharedPreferences.getInstance();
                                    String neo_id =
                                        prefs.getString('neo_id') ?? '';
                                    String pin = prefs.getString('pin') ?? '';
                                    prefs.setString('conectCode',
                                        viewModel.textController.text);

                                    if (neo_id.isNotEmpty) {
                                      context
                                          .read(ProviderService.loginProvider)
                                          .login(neo_id: neo_id, pin: pin);
                                    } else {
                                      StateService.pushReplacement(
                                          routeName: LoginPage());
                                    }
                                  } else {
                                    StateService.pop();

                                    snackBar("You entering wrong code", "Error",
                                        ContentType.failure);
                                  }
                                } else {
                                  if (response) {
                                    final SharedPreferences prefs =
                                        await SharedPreferences.getInstance();
                                    String neo_id =
                                        prefs.getString('neo_id') ?? '';
                                    String pin = prefs.getString('pin') ?? '';
                                    prefs.setString('conectCode',
                                        viewModel.textController.text);

                                    if (neo_id.isNotEmpty) {
                                      context
                                          .read(ProviderService.loginProvider)
                                          .login(neo_id: neo_id, pin: pin);
                                    } else {
                                      StateService.pushReplacement(
                                          routeName: LoginPage());
                                    }
                                  } else {
                                    StateService.pop();

                                    snackBar("You entering wrong code", "Error",
                                        ContentType.failure);
                                  }
                                }
                              } else {
                                StateService.pop();

                                snackBar(
                                    "Connect your NEO device with windows app",
                                    "Error",
                                    ContentType.failure);
                              }
                            } catch (e) {
                              StateService.pop();
                            }
                          },
                          text: 'Connect',
                        ),
                        SizedBox(height: 150.h),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }


}
