import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/l10n/app_localizations.dart';
import 'package:flutter_social_chat/core/constants/enums/router_enum.dart';
import 'package:flutter_social_chat/core/di/dependency_injector.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_state.dart';
import 'package:flutter_social_chat/presentation/blocs/chat_management/chat_management_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/chat_session/chat_session_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/phone_number_sign_in/phone_number_sign_in_cubit.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_loading_indicator.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_text.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';

/// A button that handles the sign-out process including confirmation dialog,
/// disconnection from Stream Chat, and navigation to the sign-in view.
class ProfileViewSignOutButton extends StatefulWidget {
  const ProfileViewSignOutButton({super.key});

  @override
  State<ProfileViewSignOutButton> createState() => _ProfileViewSignOutButtonState();
}

class _ProfileViewSignOutButtonState extends State<ProfileViewSignOutButton> {
  /// Flag to prevent multiple simultaneous sign-out attempts
  bool _isSigningOut = false;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context);

    return BlocListener<AuthSessionCubit, AuthSessionState>(
      listenWhen: (previous, current) =>
          !_isSigningOut || // When not signing out already
          (previous.isInProgress != current.isInProgress) || // When progress state changes
          (previous.isLoggedIn && !current.isLoggedIn), // When actually logged out
      listener: _handleAuthStateChanges,
      child: Container(
        margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _isSigningOut ? null : () => _showSignOutConfirmationDialog(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: customIndigoColor,
            foregroundColor: white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 2,
            shadowColor: black.withValues(alpha: 0.2),
          ),
          child: _buildButtonContent(localization),
        ),
      ),
    );
  }

  /// Builds the button content with icon and text
  Widget _buildButtonContent(AppLocalizations? localization) {
    return Row(
      spacing: 8,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.logout_rounded, color: white, size: 18),
        CustomText(
          text: localization?.signOut ?? '',
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: white,
        ),
      ],
    );
  }

  /// Handles auth state changes, managing loading indicator and navigation
  void _handleAuthStateChanges(BuildContext context, AuthSessionState state) {
    if (state.isInProgress) {
      _safelyShowLoadingIndicator(context);
    } else {
      _safelyHideLoadingIndicator(context);

      // Handle successful sign out - navigate only if we're actually signed out
      if (!state.isLoggedIn && !state.isInProgress && mounted && _isSigningOut) {
        _safelyNavigateToSignIn(context);
      }
    }
  }

  /// Safely shows the loading indicator
  void _safelyShowLoadingIndicator(BuildContext context) {
    if (!mounted) return;

    try {
      CustomLoadingIndicator.of(context).show();
    } catch (e) {
      // Ignore loading indicator errors
    }
  }

  /// Safely hides the loading indicator
  void _safelyHideLoadingIndicator(BuildContext context) {
    if (!mounted) return;

    try {
      CustomLoadingIndicator.of(context).hide();
    } catch (e) {
      // Ignore loading indicator errors
    }
  }

  /// Safely navigates to the sign-in view
  void _safelyNavigateToSignIn(BuildContext context) {
    Future.microtask(() {
      if (!mounted) return;

      try {
        context.go(RouterEnum.signInView.routeName);
        setState(() => _isSigningOut = false);
      } catch (e) {
        // If first navigation attempt fails, try again on next frame
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            GoRouter.of(context).go(RouterEnum.signInView.routeName);
          }
        });
      }
    });
  }

  /// Shows a confirmation dialog before signing out
  void _showSignOutConfirmationDialog(BuildContext context) {
    final localization = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: CustomText(
            text: localization?.signOut ?? '',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: customGreyColor900,
          ),
          content: CustomText(text: localization?.signOutConfirmation ?? '', color: customGreyColor800),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            Row(
              spacing: 12,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(child: _buildCancelButton(dialogContext, localization)),
                Expanded(child: _buildConfirmButton(dialogContext, context, localization)),
              ],
            ),
          ],
        );
      },
    );
  }

  /// Builds the cancel button for the confirmation dialog
  Widget _buildCancelButton(BuildContext dialogContext, AppLocalizations? localization) {
    return TextButton(
      onPressed: () => Navigator.of(dialogContext).pop(),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: CustomText(text: localization?.cancel ?? '', color: customGreyColor700),
    );
  }

  /// Builds the confirm button for the confirmation dialog
  Widget _buildConfirmButton(BuildContext dialogContext, BuildContext parentContext, AppLocalizations? localization) {
    return ElevatedButton(
      onPressed: () {
        Navigator.of(dialogContext).pop();
        _performSignOut(parentContext);
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: customIndigoColor,
        foregroundColor: white,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: CustomText(text: localization?.signOut ?? '', color: white),
    );
  }

  /// Performs the sign-out process
  Future<void> _performSignOut(BuildContext context) async {
    // Prevent multiple sign-out attempts
    if (_isSigningOut) return;
    
    setState(() => _isSigningOut = true);

    // Show loading indicator
    CustomLoadingIndicator.reset();
    _safelyShowLoadingIndicator(context);

    try {
      // Use the AuthSessionCubit for the entire sign-out process
      // which handles disconnection and data cleanup
      await context.read<AuthSessionCubit>().signOut();
    } catch (e) {
      debugPrint('Error during sign-out process: $e');
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }
}
