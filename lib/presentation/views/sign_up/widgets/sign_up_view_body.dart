import 'package:flutter/material.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/keyboard_dismiss_wrapper.dart';
import 'package:flutter_social_chat/presentation/gen/assets.gen.dart';
import 'package:flutter_social_chat/presentation/views/sign_up/widgets/sign_up_view_input_card.dart';
import 'package:lottie/lottie.dart';

class SignUpViewBody extends StatelessWidget {
  const SignUpViewBody({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return KeyboardDismissWrapper(
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: size.width,
            height: size.height / 2.4,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [customOrangeColor, customOrangeColorSecondary],
              ),
              borderRadius: BorderRadius.only(bottomRight: Radius.circular(40), bottomLeft: Radius.circular(40)),
            ),
          ),
          Lottie.asset(
            Assets.animations.chatAnimation,
            width: size.width / 1.5,
            repeat: true,
            frameRate: const FrameRate(30),
            options: LottieOptions(
              enableMergePaths: true,
            ),
          ),
          const SignUpViewInputCard(),
        ],
      ),
    );
  }
}
