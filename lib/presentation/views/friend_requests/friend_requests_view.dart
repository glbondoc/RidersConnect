import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/core/di/dependency_injector.dart';
import 'package:flutter_social_chat/core/interfaces/i_auth_repository.dart';
import 'package:flutter_social_chat/domain/models/auth/auth_user_model.dart';
import 'package:flutter_social_chat/core/constants/enums/auth_failure_enum.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_state.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_progress_indicator.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_text.dart';
import 'package:fpdart/fpdart.dart' hide Unit, State;
import 'package:go_router/go_router.dart';

class FriendRequestsView extends StatefulWidget {
  const FriendRequestsView({super.key});

  @override
  State<FriendRequestsView> createState() => _FriendRequestsViewState();
}

class _FriendRequestsViewState extends State<FriendRequestsView> {
  List<AuthUserModel>? _requesters;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRequesters();
  }

  Future<void> _fetchRequesters() async {
    final ids = context.read<AuthSessionCubit>().state.authUser.friendRequests;
    if (ids.isEmpty) {
      if (mounted) {
        setState(() {
          _requesters = [];
          _isLoading = false;
        });
      }
      return;
    }

    final result = await getIt<IAuthRepository>().getUsersByIds(ids);
    result.fold(
      (failure) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      },
      (users) {
        if (mounted) {
          setState(() {
            _requesters = users;
            _isLoading = false;
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundGrey,
      appBar: AppBar(
        backgroundColor: white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back, color: black),
          onPressed: () => context.pop(),
        ),
        title: const CustomText(text: 'Friend Requests', fontWeight: FontWeight.bold),
      ),
      body: BlocBuilder<AuthSessionCubit, AuthSessionState>(
        builder: (context, state) {
          final ids = state.authUser.friendRequests;
          
          if (ids.isEmpty) {
            return const Center(child: CustomText(text: 'No pending requests'));
          }

          return FutureBuilder<Either<AuthFailureEnum, List<AuthUserModel>>>(
            future: getIt<IAuthRepository>().getUsersByIds(ids),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CustomProgressIndicator(progressIndicatorColor: customIndigoColor));
              }
              
              if (!snapshot.hasData || snapshot.data!.isLeft()) {
                return const Center(child: CustomText(text: 'Error loading requests'));
              }

              final users = snapshot.data!.getOrElse((_) => []);
              
              if (users.isEmpty) {
                return const Center(child: CustomText(text: 'No pending requests'));
              }

              return ListView.builder(
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundImage: user.photoUrl != null && user.photoUrl!.isNotEmpty
                          ? NetworkImage(user.photoUrl!)
                          : null,
                      child: user.photoUrl == null || user.photoUrl!.isEmpty
                          ? const Icon(Icons.person)
                          : null,
                    ),
                    title: CustomText(text: user.userName ?? 'Unknown User', fontWeight: FontWeight.w600),
                    subtitle: CustomText(text: '@${user.userName?.toLowerCase().replaceAll(' ', '')}', fontSize: 12, color: customGreyColor600),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.check_circle, color: Colors.green),
                          onPressed: () => context.read<AuthSessionCubit>().acceptFriendRequest(user.id),
                        ),
                        IconButton(
                          icon: const Icon(Icons.cancel, color: Colors.red),
                          onPressed: () => context.read<AuthSessionCubit>().declineFriendRequest(user.id),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
