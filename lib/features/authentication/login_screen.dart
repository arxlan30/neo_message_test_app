import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../constants/app_colors.dart';
import '../../services/provider_service.dart';
import '../../services/state_service.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/buttons.dart';
import '../../widgets/snack_bar.dart';
import '../home_screen/home.dart';

class LoginPage extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(ProviderService.loginProvider);

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 243, 243, 243),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(height: 50.h),
                //logo
                const Icon(
                  Icons.lock_person,
                  color: AppColors.blueShade3,
                  size: 150,
                ),
                SizedBox(height: 5.h),
                //welcome back you been missed

                Text(
                  'Welcome please enter your login credentials',
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 20.h),

                //username
                MyTextField(
                  controller: viewModel.neoIdTextController,
                  hintText: 'Enter Your NEO ID',
                  obscureText: false,
                ),

                SizedBox(height: 10.h),
                //password
                MyTextField(
                  controller: viewModel.pinTextController,
                  hintText: 'Enter PIN CODE',
                  obscureText: true,
                ),
                SizedBox(height: 10.h),

                //sign in button
                MyButtonForAuth(
                  onTap: () {
                    if (viewModel.pinTextController.text.trim().isEmpty ||
                        viewModel.neoIdTextController.text.trim().isEmpty) {
                      snackBar(
                          "Enter Credentials", "Error", ContentType.failure);
                    } else {
                      viewModel.login();
                    }
                  },
                  text: 'Sign In',
                ),
                SizedBox(height: 150.h),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
