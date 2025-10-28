import 'dart:developer';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:neo_messaging_app/features/home_screen/connect_screen.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/buttons.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    log(StateService.currentUser!.image!);
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 10.h,
              ),
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 50.r,
                      backgroundImage: CachedNetworkImageProvider(
                        "${StateService.windowsIpAddress!.trim()}:8080/media?url=${StateService.currentUser!.image!.trim()}",
                      ),
                    ),
                    // Positioned(
                    //   bottom: 0,
                    //   right: 0,
                    //   child: Container(
                    //     decoration: const BoxDecoration(
                    //       color: Colors.white,
                    //       shape: BoxShape.circle,
                    //     ),
                    //     child: IconButton(
                    //       icon: const Icon(Icons.edit),
                    //       onPressed: () {
                    //         // Logic to edit or change profile picture
                    //       },
                    //     ),
                    //   ),
                    // ),
                  ],
                ),
              ),
              SizedBox(
                height: 25.h,
              ),
              // Primary Contact
              const Text(
                'Name',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(
                height: 5.h,
              ),
              Text(
                StateService.currentUser!.name!, // Replace with actual data
                style: const TextStyle(fontSize: 16),
              ),
              SizedBox(
                height: 5.h,
              ),
              // Secondary Contact
              const Text(
                'Network Name',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(
                height: 5.h,
              ),
              Text(
                StateService.currentUser!.networkName!,
                // Replace with actual data
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 20),

              // About Section
              const Text(
                'About',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(
                height: 5.h,
              ),
              Text(
                StateService.currentUser!.about ?? "",
                style: const TextStyle(fontSize: 16),
              ),
              SizedBox(
                height: 60.h,
              ),
              MyButtonForAuth(
                onTap: () async {
                  final SharedPreferences prefs =
                      await SharedPreferences.getInstance();

                  await prefs.clear();

                  StateService.pushReplacement(routeName: ConnectScreen());
                },
                text: 'Log out',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
