import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';



class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                      backgroundImage: const NetworkImage(
                          "https://i.pravatar.cc/300?u=e52552f4-835d-4dbe-ba77-b076e659774d"),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () {
                            // Logic to edit or change profile picture
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 25.h,
              ),
              // Primary Contact
              const Text(
                'Primary Contact',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(
                height: 5.h,
              ),
              const Text(
                '+60 234 567 890', // Replace with actual data
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(
                height: 5.h,
              ),
              // Secondary Contact
              const Text(
                'Secondary Contact',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(
                height: 5.h,
              ),
              const Text(
                '+60 987 654 321', // Replace with actual data
                style: TextStyle(fontSize: 16),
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
              const Text(
                'This is a brief bio about the user. It includes some details about their interests, background, and other relevant information.',
                // Replace with actual data
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
