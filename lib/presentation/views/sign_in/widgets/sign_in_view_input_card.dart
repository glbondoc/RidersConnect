import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/l10n/app_localizations.dart';
import 'package:flutter_social_chat/presentation/blocs/login/login_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/login/login_state.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/animated_gradient_button.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_text.dart';
import 'package:flutter_social_chat/core/constants/enums/router_enum.dart';
import 'package:go_router/go_router.dart';

/// Card component that contains the username and password input form
class SignInViewInputCard extends StatelessWidget {
  const SignInViewInputCard({super.key});

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final localizations = AppLocalizations.of(context);

    final String signIn = localizations?.signIn ?? 'Sign In';
    final String continueText = localizations?.continueText ?? 'Continue';

    return BlocBuilder<LoginCubit, LoginState>(
      buildWhen: (previous, current) =>
          previous.username != current.username || previous.password != current.password,
      builder: (context, state) {
        final bool isInputValidated = state.username.isNotEmpty && state.password.isNotEmpty;

        return Container(
          width: size.width,
          padding: EdgeInsets.only(top: size.height / 3, right: 24, left: 24, bottom: 24),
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
                  CustomText(
                    text: signIn,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: customOrangeColor,
                  ),
                  const SizedBox(height: 16),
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
                    onChanged: (val) => context.read<LoginCubit>().usernameChanged(val),
                  ),
                  const SizedBox(height: 16),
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
                    onChanged: (val) => context.read<LoginCubit>().passwordChanged(val),
                  ),
                  const SizedBox(height: 24),
                  AnimatedGradientButton(
                    text: continueText,
                    isEnabled: isInputValidated,
                    onPressed: () => _handleSubmit(context, isInputValidated),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        context.go(RouterEnum.signUpView.routeName);
                      },
                      child: RichText(
                        text: const TextSpan(
                          text: "Don't have an account? ",
                          style: TextStyle(color: customGreyColor600),
                          children: [
                            TextSpan(
                              text: "Sign Up",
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
      context.read<LoginCubit>().loginWithCredentials();
    }
  }
}
