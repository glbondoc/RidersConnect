import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/l10n/app_localizations.dart';
import 'package:flutter_social_chat/core/constants/enums/router_enum.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_state.dart';
import 'package:flutter_social_chat/presentation/blocs/chat_management/chat_management_cubit.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_text.dart';
import 'package:flutter_social_chat/presentation/views/dashboard/widgets/dashboard_view_messages_card.dart';
import 'package:go_router/go_router.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';

/// A header widget for the Channels page displaying the user's status, title, and profile avatar.
class DashboardViewHeader extends StatelessWidget {
  const DashboardViewHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 16),
      decoration: BoxDecoration(
        color: white,
        boxShadow: [
          BoxShadow(color: customGreyColor300.withValues(alpha: 0.2), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: customOrangeColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          const SizedBox(
                            width: 8,
                            height: 8,
                            child: DecoratedBox(
                              decoration: BoxDecoration(color: successColor, shape: BoxShape.circle),
                            ),
                          ),
                          CustomText(
                            text: AppLocalizations.of(context)?.online ?? '',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: customOrangeColor,
                          ),
                        ],
                      ),
                    ),
                    CustomText(
                      text: AppLocalizations.of(context)?.dashboard ?? '',
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  BlocBuilder<AuthSessionCubit, AuthSessionState>(
                    builder: (context, state) {
                      final requestCount = state.authUser.friendRequests.length;
                      return Stack(
                        children: [
                          IconButton(
                            onPressed: () => context.push(RouterEnum.friendRequestsView.routeName),
                            icon: Icon(CupertinoIcons.person_badge_plus, color: customOrangeColor, size: 28),
                          ),
                          if (requestCount > 0)
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                child: Text(
                                  '$requestCount',
                                  style: const TextStyle(color: white, fontSize: 10, fontWeight: FontWeight.bold),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  IconButton(
                    onPressed: () {
                      final controller = TextEditingController();
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Open Group Chat by ID'),
                          content: TextField(
                            controller: controller,
                            decoration: const InputDecoration(hintText: 'Enter Group ID'),
                          ),
                          actions: [
                            TextButton(onPressed: () => context.pop(), child: const Text('Cancel')),
                            ElevatedButton(
                              onPressed: () {
                                if (controller.text.isNotEmpty) {
                                  context.read<ChatManagementCubit>().joinChannel(channelId: controller.text);
                                  context.pop();
                                }
                              },
                              child: const Text('Open'),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: Icon(CupertinoIcons.group, color: customOrangeColor, size: 28),
                  ),
                  IconButton(
                    onPressed: () => context.push(RouterEnum.userSearchView.routeName),
                    icon: Icon(CupertinoIcons.search, color: customOrangeColor, size: 28),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => context.go(RouterEnum.profileView.routeName),
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [customOrangeColor, customOrangeColorSecondary],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: customGreyColor400.withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(color: white, width: 3),
                      ),
                      child: _buildUserAvatar(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          const DashboardViewMessagesCard(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  /// Build the current user's avatar
  Widget _buildUserAvatar(BuildContext context) {
    // Get the current user from the Stream chat context
    final User? currentUser = StreamChat.of(context).client.state.currentUser;

    if (currentUser?.image != null && currentUser!.image!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Image.network(
          currentUser.image!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(Icons.person, color: white, size: 26),
        ),
      );
    }

    return const Icon(Icons.person, color: white, size: 26);
  }
}
