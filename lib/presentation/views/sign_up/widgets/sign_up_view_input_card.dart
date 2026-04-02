import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/presentation/blocs/register/register_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/register/register_state.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/animated_gradient_button.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_text.dart';
import 'package:flutter_social_chat/core/constants/enums/router_enum.dart';
import 'package:go_router/go_router.dart';

class SignUpViewInputCard extends StatelessWidget {
  const SignUpViewInputCard({super.key});

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);

    return BlocBuilder<RegisterCubit, RegisterState>(
      buildWhen: (previous, current) =>
          previous.name != current.name ||
          previous.username != current.username || 
          previous.password != current.password,
      builder: (context, state) {
        final bool isInputValidated = state.name.isNotEmpty && state.username.isNotEmpty && state.password.isNotEmpty;

        return Container(
          width: size.width,
          padding: EdgeInsets.only(top: size.height / 4, right: 24, left: 24, bottom: 24),
          child: Card(
            color: white,
            elevation: 8,
            shadowColor: customOrangeColor.withValues(alpha: 0.2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CustomText(
                    text: 'Create Account',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: customOrangeColor,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Display Name',
                      prefixIcon: const Icon(Icons.badge_outlined, color: customOrangeColor),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: customGreyColor300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: customOrangeColor, width: 2),
                      ),
                    ),
                    onChanged: (val) => context.read<RegisterCubit>().nameChanged(val),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Username',
                      prefixIcon: const Icon(Icons.person_outline, color: customOrangeColor),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: customGreyColor300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: customOrangeColor, width: 2),
                      ),
                    ),
                    onChanged: (val) => context.read<RegisterCubit>().usernameChanged(val),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    obscureText: true,
                    decoration: InputDecoration(
                      hintText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline, color: customOrangeColor),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: customGreyColor300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: customOrangeColor, width: 2),
                      ),
                    ),
                    onChanged: (val) => context.read<RegisterCubit>().passwordChanged(val),
                  ),
                  const SizedBox(height: 24),
                  AnimatedGradientButton(
                    text: 'Sign Up',
                    isEnabled: isInputValidated,
                    onPressed: () => _handleSubmit(context, isInputValidated),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        context.go(RouterEnum.signInView.routeName);
                      },
                      child: RichText(
                        text: const TextSpan(
                          text: 'Already have an account? ',
                          style: TextStyle(color: customGreyColor600),
                          children: [
                            TextSpan(
                              text: 'Sign In',
                              style: TextStyle(color: customOrangeColor, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleSubmit(BuildContext context, bool isInputValidated) {
    if (isInputValidated) {
      context.read<RegisterCubit>().registerWithCredentials();
    }
  }
}
