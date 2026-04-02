import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/core/constants/enums/router_enum.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_cubit.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_text.dart';
import 'package:go_router/go_router.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';

class ChannelInfoView extends StatefulWidget {
  final Channel channel;
  const ChannelInfoView({super.key, required this.channel});

  @override
  State<ChannelInfoView> createState() => _ChannelInfoViewState();
}

class _ChannelInfoViewState extends State<ChannelInfoView> {
  late StreamChannelListController _controller;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _removeMember(Member member) async {
    final result = await widget.channel.removeMembers([member.userId!]);
    if (mounted) {
      setState(() {}); // Refresh UI
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${member.user?.name} removed from group')),
      );
    }
  }

  Future<void> _addMember(String userId) async {
    await widget.channel.addMembers([userId]);
    if (mounted) {
      setState(() {});
      context.pop(); // Close dialog
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Member added to group')),
      );
    }
  }

  void _showAddMemberDialog() {
    final friends = context.read<AuthSessionCubit>().state.authUser.friends;
    final currentMemberIds = widget.channel.state?.members.map((m) => m.userId).toSet() ?? {};
    
    final nonMemberFriends = friends.where((f) => !currentMemberIds.contains(f)).toList();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Member'),
        content: nonMemberFriends.isEmpty
            ? const Text('No friends available to add.')
            : SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: nonMemberFriends.length,
                  itemBuilder: (context, index) {
                    final friendId = nonMemberFriends[index];
                    return UserListTile(
                      userId: friendId,
                      onTap: () => _addMember(friendId),
                    );
                  },
                ),
              ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = StreamChat.of(context).client.state.currentUser?.id;
    final isOwner = widget.channel.createdBy?.id == currentUserId;
    final members = widget.channel.state?.members ?? [];

    return Scaffold(
      backgroundColor: backgroundGrey,
      appBar: AppBar(
        backgroundColor: white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back, color: black),
          onPressed: () => context.pop(),
        ),
        title: const CustomText(text: 'Group Info', fontWeight: FontWeight.w700),
        actions: [
          // All members can add others
          IconButton(
            icon: const Icon(Icons.person_add_rounded, color: customIndigoColor),
            onPressed: _showAddMemberDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundImage: widget.channel.image != null ? NetworkImage(widget.channel.image!) : null,
                  child: widget.channel.image == null ? const Icon(Icons.group, size: 50) : null,
                ),
                const SizedBox(height: 12),
                CustomText(text: widget.channel.name ?? 'Group Chat', fontSize: 22, fontWeight: FontWeight.w700),
                CustomText(text: '${members.length} Members', color: customGreyColor600),
                const SizedBox(height: 8),
                SelectableText(
                  'ID: ${widget.channel.id}',
                  style: const TextStyle(fontSize: 12, color: customGreyColor500, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: members.length,
                itemBuilder: (context, index) {
                  final member = members[index];
                  final isMemberOwner = widget.channel.createdBy?.id == member.userId;
                  final isMe = member.userId == currentUserId;

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundImage: member.user?.image != null ? NetworkImage(member.user!.image!) : null,
                      child: member.user?.image == null ? const Icon(Icons.person) : null,
                    ),
                    title: CustomText(
                      text: member.user?.name ?? 'Unknown',
                      fontWeight: FontWeight.w600,
                    ),
                    subtitle: Row(
                      children: [
                        if (isMemberOwner)
                          const CustomText(text: 'Admin / Creator • ', fontSize: 12, color: customIndigoColor, fontWeight: FontWeight.bold),
                        if (isMe) const CustomText(text: 'You', fontSize: 12, color: customGreyColor600),
                      ],
                    ),
                    trailing: (isOwner && !isMemberOwner && !isMe)
                        ? IconButton(
                            icon: const Icon(Icons.person_remove_rounded, color: errorColor),
                            tooltip: 'Kick Member',
                            onPressed: () => _removeMember(member),
                          )
                        : null,
                  );
                },
              ),
            ),
          ),
          // Leave Group Button
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Leave Group'),
                      content: const Text('Are you sure you want to leave this group?'),
                      actions: [
                        TextButton(onPressed: () => context.pop(false), child: const Text('Cancel')),
                        TextButton(onPressed: () => context.pop(true), child: const Text('Leave', style: TextStyle(color: errorColor))),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    final myId = StreamChat.of(context).client.state.currentUser?.id;
                    if (myId != null) {
                      await widget.channel.removeMembers([myId]);
                      if (mounted) {
                        context.go(RouterEnum.dashboardView.routeName);
                      }
                    }
                  }
                },
                icon: const Icon(Icons.exit_to_app_rounded, color: errorColor),
                label: const Text('Leave Group', style: TextStyle(color: errorColor)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: errorColor),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class UserListTile extends StatelessWidget {
  final String userId;
  final VoidCallback onTap;

  const UserListTile({super.key, required this.userId, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // In a real app, you would fetch user details from Stream or Firestore
    // For now, we'll use a placeholder or handle it via a FutureBuilder
    return FutureBuilder<User>(
      future: StreamChat.of(context).client.queryUsers(filter: Filter.equal('id', userId)).then((r) => r.users.first),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final user = snapshot.data!;
        return ListTile(
          leading: CircleAvatar(
            backgroundImage: user.image != null ? NetworkImage(user.image!) : null,
            child: user.image == null ? const Icon(Icons.person) : null,
          ),
          title: Text(user.name),
          trailing: const Icon(Icons.add, color: customIndigoColor),
          onTap: onTap,
        );
      },
    );
  }
}
