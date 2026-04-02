import 'package:flutter/material.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_text.dart';

class TarlacSpotsView extends StatelessWidget {
  const TarlacSpotsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const CustomText(
          text: 'Tarlac Spots',
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        backgroundColor: white,
        elevation: 0,
        centerTitle: true,
      ),
      backgroundColor: backgroundGrey,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.place_rounded,
              size: 80,
              color: customIndigoColor,
            ),
            const SizedBox(height: 24),
            const CustomText(
              text: 'Explore Tarlac Spots',
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
            const SizedBox(height: 12),
            CustomText(
              text: 'Coming soon! Discover beautiful places in Tarlac.',
              fontSize: 16,
              color: customGreyColor600,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
