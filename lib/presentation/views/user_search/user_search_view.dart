import 'dart:io' show Platform;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/core/constants/enums/router_enum.dart';
import 'package:flutter_social_chat/core/di/dependency_injector.dart';
import 'package:flutter_social_chat/core/interfaces/i_auth_repository.dart';
import 'package:flutter_social_chat/domain/models/auth/auth_user_model.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/chat_management/chat_management_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/chat_management/chat_management_state.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_progress_indicator.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_text.dart';
import 'package:go_router/go_router.dart';

class UserSearchView extends StatefulWidget {
  const UserSearchView({super.key});

  @override
  State<UserSearchView> createState() => _UserSearchViewState();
}

class _UserSearchViewState extends State<UserSearchView> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _locallySentRequests = {};
  List<AuthUserModel> _searchResults = [];
  bool _isLoading = false;
  String _query = '';

  Future<void> _onSearchChanged(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _query = '';
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _query = query;
    });

    final result = await getIt<IAuthRepository>().searchUsersByUsername(query);

    result.fold(
          (failure) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error searching users')),
        );
      },
          (users) {
        if (!mounted) return;
        setState(() {
          _searchResults = users;
          _isLoading = false;
        });
      },
    );
  }

  Future<void> _sendFriendRequest(AuthUserModel user) async {
    final authCubit = context.read<AuthSessionCubit>();

    await authCubit.sendFriendRequest(user.id);

    if (!mounted) return;

    final hasError = authCubit.state.hasError;
    if (hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send friend request to ${user.userName ?? 'user'}')),
      );
      return;
    }

    setState(() {
      _locallySentRequests.add(user.id);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Friend request sent to ${user.userName ?? 'user'}')),
    );

    context.push(RouterEnum.friendRequestsView.routeName);
  }

  Future<void> _removeFriend(AuthUserModel user) async {
    await context.read<AuthSessionCubit>().removeFriend(user.id);

    if (!mounted) return;

    final hasError = context.read<AuthSessionCubit>().state.hasError;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          hasError
              ? 'Failed to remove ${user.userName ?? 'user'}'
              : 'Removed ${user.userName ?? 'user'} from friends',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthSessionCubit>().state;
    final currentUser = authState.authUser;
    final currentFriends = currentUser.friends;

    return BlocListener<ChatManagementCubit, ChatManagementState>(
      listener: (context, state) async {
        if (state.isChannelCreated && state.activatedChannel != null) {
          await context.push(
            RouterEnum.chatView.routeName,
            extra: state.activatedChannel,
          );

          if (mounted) {
            context.read<ChatManagementCubit>().reset();
          }
        }
      },
      child: Scaffold(
        backgroundColor: backgroundGrey,
        appBar: AppBar(
          backgroundColor: white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(CupertinoIcons.back, color: black),
            onPressed: () => context.pop(),
          ),
          title: TextField(
            controller: _searchController,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Search username...',
              border: InputBorder.none,
            ),
            onChanged: _onSearchChanged,
          ),
        ),
        body: _isLoading
            ? const Center(
          child: CustomProgressIndicator(
            progressIndicatorColor: customOrangeColor,
          ),
        )
            : _searchResults.isEmpty && _query.isNotEmpty
            ? const Center(child: CustomText(text: 'No users found'))
            : ListView.builder(
          itemCount: _searchResults.length,
          itemBuilder: (context, index) {
            final user = _searchResults[index];
            final isFriend = currentFriends.contains(user.id);
            final hasSentRequest =
                _locallySentRequests.contains(user.id) ||
                    user.friendRequests.contains(currentUser.id);
            final hasReceivedRequest =
            currentUser.friendRequests.contains(user.id);

            return ListTile(
              onTap: () {
                context.read<ChatManagementCubit>().startPrivateChat(user.id);
              },
              leading: CircleAvatar(
                backgroundImage: user.photoUrl != null && user.photoUrl!.isNotEmpty
                    ? NetworkImage(user.photoUrl!)
                    : null,
                child: user.photoUrl == null || user.photoUrl!.isEmpty
                    ? const Icon(Icons.person)
                    : null,
              ),
              title: CustomText(
                text: user.userName ?? 'Unknown User',
                fontWeight: FontWeight.w600,
              ),
              subtitle: CustomText(
                text: '@${user.userName ?? ''}',
                fontSize: 12,
                color: customGreyColor600,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isFriend)
                    ElevatedButton(
                      onPressed: () => _removeFriend(user),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: customGreyColor200,
                        foregroundColor: black,
                        elevation: 0,
                        shape: Platform.isIOS
                            ? const StadiumBorder()
                            : RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Remove'),
                    )
                  else if (hasSentRequest)
                    ElevatedButton(
                      onPressed: null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: customGreyColor100,
                        foregroundColor: customGreyColor500,
                        elevation: 0,
                        shape: Platform.isIOS
                            ? const StadiumBorder()
                            : RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Sent'),
                    )
                  else if (hasReceivedRequest)
                      ElevatedButton(
                        onPressed: () {
                          context.read<AuthSessionCubit>().acceptFriendRequest(user.id);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: white,
                          elevation: 0,
                          shape: Platform.isIOS
                              ? const StadiumBorder()
                              : RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Accept'),
                      )
                    else
                      ElevatedButton(
                        onPressed: () => _sendFriendRequest(user),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: customOrangeColor,
                          foregroundColor: white,
                          elevation: 0,
                          shape: Platform.isIOS
                              ? const StadiumBorder()
                              : RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Add Friend'),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
