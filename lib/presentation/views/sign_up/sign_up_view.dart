import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/core/constants/enums/auth_failure_enum.dart';
import 'package:flutter_social_chat/core/constants/enums/router_enum.dart';
import 'package:flutter_social_chat/core/di/dependency_injector.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_state.dart';
import 'package:flutter_social_chat/presentation/blocs/register/register_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/register/register_state.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_app_bar.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_loading_indicator.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/popscope_scaffold.dart';
import 'package:flutter_social_chat/presentation/views/sign_up/widgets/sign_up_view_body.dart';
import 'package:go_router/go_router.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';

class SignUpView extends StatefulWidget {
  const SignUpView({super.key});

  @override
  State<SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<SignUpView> {
  @override
  void initState() {
    super.initState();
    CustomLoadingIndicator.reset();
    _resetStreamChatIfNeeded();
    _initializeSignUpState();
  }

  void _initializeSignUpState() {
    Future.microtask(() {
      if (!mounted) return;
      context.read<RegisterCubit>().reset();

      final authSessionCubit = context.read<AuthSessionCubit>();
      if (authSessionCubit.state.isInProgress) {
        _safelyShowLoadingIndicator();
      }
    });
  }

  void _resetStreamChatIfNeeded() {
    try {
      final client = getIt<StreamChatClient>();
      if (client.state.currentUser != null) {
        _cleanupStreamChat(client);
      }
    } catch (e) {
      // Ignore
    }
  }

  void _cleanupStreamChat(StreamChatClient client) {
    for (final entry in client.state.channels.entries) {
      try {
        entry.value.dispose();
      } catch (e) {
        // Ignore
      }
    }
    Future.delayed(const Duration(milliseconds: 100), () {
      client.disconnectUser(flushChatPersistence: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthSessionCubit, AuthSessionState>(
      listenWhen: (previous, current) =>
          previous.isInProgress != current.isInProgress ||
          previous.isLoggedIn != current.isLoggedIn,
      listener: _handleAuthSessionChanges,
      child: BlocConsumer<RegisterCubit, RegisterState>(
        listenWhen: (previous, current) =>
            previous.authFailureOrSuccessOption != current.authFailureOrSuccessOption ||
            previous.isInProgress != current.isInProgress,
        listener: _handleStateChanges,
        builder: (context, state) {
          return PopScopeScaffold(
            resizeToAvoidBottomInset: false,
            body: const SignUpViewBody(),
            appBar: CustomAppBar(backgroundColor: customOrangeColor, title: 'Sign Up', titleColor: white),
          );
        },
      ),
    );
  }

  void _handleAuthSessionChanges(BuildContext context, AuthSessionState state) {
    if (!mounted) return;

    // When auth session is done connecting and user is logged in, navigate
    if (!state.isInProgress && state.isLoggedIn) {
      _safelyHideLoadingIndicator();
      if (state.authUser.isOnboardingCompleted) {
        context.go(RouterEnum.dashboardView.routeName);
      } else {
        context.go(RouterEnum.onboardingView.routeName);
      }
    }
  }

  void _handleStateChanges(BuildContext context, RegisterState state) {
    if (!mounted) return;

    _handleLoadingState(state);
    _handleResultState(state);
  }

  void _handleLoadingState(RegisterState state) {
    if (state.isInProgress) {
      _safelyShowLoadingIndicator();
    } else {
      _safelyHideLoadingIndicator();
    }
  }

  void _handleResultState(RegisterState state) {
    state.authFailureOrSuccessOption.fold(
      () {},
      (either) => either.fold(
        (failure) {
          _safelyHideLoadingIndicator();
          _showErrorToast(failure);
        },
        (_) {
          _safelyHideLoadingIndicator();
        },
      ),
    );
  }

  void _safelyShowLoadingIndicator() {
    if (!mounted) return;
    try {
      CustomLoadingIndicator.of(context).show();
    } catch (e) {
      // Ignore
    }
  }

  void _safelyHideLoadingIndicator() {
    if (!mounted) return;
    try {
      CustomLoadingIndicator.of(context).hide();
    } catch (e) {
      // Ignore
    }
  }

  void _showErrorToast(AuthFailureEnum authFailure) {
    if (!mounted) return;
    final errorMessage = _getErrorMessageForFailure(authFailure);
    BotToast.showText(text: errorMessage);
  }

  String _getErrorMessageForFailure(AuthFailureEnum authFailure) {
    switch (authFailure) {
      case AuthFailureEnum.serverError:
        return 'Server Error';
      case AuthFailureEnum.tooManyRequests:
        return 'Too many requests. Try again later.';
      case AuthFailureEnum.deviceNotSupported:
        return 'Device Not Supported';
      case AuthFailureEnum.smsTimeout:
        return 'SMS Timeout';
      case AuthFailureEnum.sessionExpired:
        return 'Session Expired';
      case AuthFailureEnum.invalidVerificationCode:
        return 'Invalid Verification Code';
      case AuthFailureEnum.invalidCredentials:
        return 'Invalid username or password';
      case AuthFailureEnum.usernameAlreadyInUse:
        return 'Username already exists';
      case AuthFailureEnum.weakPassword:
        return 'Password is too weak';
      case AuthFailureEnum.operationNotAllowed:
        return 'Email/Password sign-in not enabled in Firebase Console';
      case AuthFailureEnum.permissionDenied:
        return 'Database permission denied (Check Firestore rules)';
    }
  }
}
