import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/l10n/app_localizations.dart';
import 'package:flutter_social_chat/core/constants/enums/auth_failure_enum.dart';
import 'package:flutter_social_chat/core/constants/enums/router_enum.dart';
import 'package:flutter_social_chat/core/di/dependency_injector.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_state.dart';
import 'package:flutter_social_chat/presentation/blocs/login/login_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/login/login_state.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_app_bar.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_loading_indicator.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/popscope_scaffold.dart';
import 'package:flutter_social_chat/presentation/views/sign_in/widgets/sign_in_view_body.dart';
import 'package:go_router/go_router.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';

/// A view that handles username and password sign-in functionality
class SignInView extends StatefulWidget {
  const SignInView({super.key});

  @override
  State<SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<SignInView> {
  @override
  void initState() {
    super.initState();
    // Reset loading indicator and SignIn cubit on entry
    CustomLoadingIndicator.reset();

    // Reset Stream Chat client if needed
    _resetStreamChatIfNeeded();

    // Reset the PhoneNumberSignInCubit state
    _initializeSignInState();
  }

  void _initializeSignInState() {
    Future.microtask(() {
      if (!mounted) return;

      context.read<LoginCubit>().reset();

      final authSessionCubit = context.read<AuthSessionCubit>();
      if (authSessionCubit.state.isInProgress) {
        _safelyShowLoadingIndicator();
      }
    });
  }

  /// Properly disconnects Stream Chat if a user session is still active
  void _resetStreamChatIfNeeded() {
    try {
      final client = getIt<StreamChatClient>();
      if (client.state.currentUser != null) {
        _cleanupStreamChat(client);
      }
    } catch (e) {
      // Ignore Stream Chat reset errors
    }
  }

  /// Performs a clean disconnect of the Stream Chat client
  void _cleanupStreamChat(StreamChatClient client) {
    // First, close any open channels to prevent resource leaks
    for (final entry in client.state.channels.entries) {
      try {
        entry.value.dispose();
      } catch (e) {
        // Ignore individual channel disposal errors
      }
    }

    // Add a delay to ensure channel disposal has completed
    Future.delayed(const Duration(milliseconds: 100), () {
      // Then disconnect the user with persistence flush
      client.disconnectUser(flushChatPersistence: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final String appBarTitle = AppLocalizations.of(context)?.signIn ?? 'Sign In';

    return BlocListener<AuthSessionCubit, AuthSessionState>(
      listenWhen: (previous, current) =>
          previous.isInProgress != current.isInProgress ||
          previous.isLoggedIn != current.isLoggedIn,
      listener: _handleAuthSessionChanges,
      child: BlocConsumer<LoginCubit, LoginState>(
        listenWhen: (previous, current) =>
            previous.authFailureOrSuccessOption != current.authFailureOrSuccessOption ||
            previous.isInProgress != current.isInProgress,
        listener: _handleStateChanges,
        builder: (context, state) {
          return PopScopeScaffold(
            resizeToAvoidBottomInset: false,
            body: const SignInViewBody(),
            appBar: CustomAppBar(backgroundColor: customOrangeColor, title: appBarTitle, titleColor: white),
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

  void _handleStateChanges(BuildContext context, LoginState state) {
    if (!mounted) return;

    _handleLoadingState(state);
    _handleResultState(state);
  }

  void _handleLoadingState(LoginState state) {
    if (state.isInProgress) {
      _safelyShowLoadingIndicator();
    } else {
      _safelyHideLoadingIndicator();
    }
  }

  void _handleResultState(LoginState state) {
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
      // Ignore errors
    }
  }

  void _safelyHideLoadingIndicator() {
    if (!mounted) return;

    try {
      CustomLoadingIndicator.of(context).hide();
    } catch (e) {
      // Ignore errors
    }
  }

  void _showErrorToast(AuthFailureEnum authFailure) {
    if (!mounted) return;

    final errorMessage = _getErrorMessageForFailure(authFailure);
    BotToast.showText(text: errorMessage);
  }

  String _getErrorMessageForFailure(AuthFailureEnum authFailure) {
    if (!mounted) return '';

    final localizations = AppLocalizations.of(context);

    return switch (authFailure) {
      AuthFailureEnum.serverError => localizations?.serverError ?? '',
      AuthFailureEnum.tooManyRequests => localizations?.tooManyRequests ?? '',
      AuthFailureEnum.deviceNotSupported => localizations?.deviceNotSupported ?? '',
      AuthFailureEnum.smsTimeout => localizations?.smsTimeout ?? '',
      AuthFailureEnum.sessionExpired => localizations?.sessionExpired ?? '',
      AuthFailureEnum.invalidVerificationCode => localizations?.invalidVerificationCode ?? '',
      AuthFailureEnum.invalidCredentials => 'Invalid username or password',
      AuthFailureEnum.usernameAlreadyInUse => 'Username already exists',
      AuthFailureEnum.weakPassword => 'Password is too weak',
      AuthFailureEnum.operationNotAllowed => 'Email/Password sign-in not enabled in Firebase Console',
      AuthFailureEnum.permissionDenied => 'Database permission denied (Check Firestore rules)',
    };
  }
}
