import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

class MyButton extends StatelessWidget {
  final String title;
  final Function() onTap;
  const MyButton({super.key, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.blueShade2,
            borderRadius: BorderRadius.all(Radius.circular(50),),
          ),
          padding: const EdgeInsets.symmetric(vertical: 10,horizontal: 20),
          child: Text(title,style: AppTextStyles.headline6.copyWith(color: AppColors.white),),
        ),
      ),
    );
  }
}


class MyButtonForAuth extends StatelessWidget {
  final Function()? onTap;
  final String text;
  const MyButtonForAuth({
    super.key,
    required this.onTap,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () {}, // Ensures no error if onTap is null
      child: Container(
        padding: const EdgeInsets.all(22),
        margin: const EdgeInsets.symmetric(horizontal: 25),
        decoration: BoxDecoration(
          color: AppColors.blueShade3,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            text,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ),
      ),
    );
  }
}