import 'package:flutter/material.dart';
import 'package:flutter_social_chat/l10n/app_localizations.dart';
import 'package:flutter_social_chat/core/constants/enums/router_enum.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/presentation/design_system/widgets/custom_text.dart';
import 'package:go_router/go_router.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';

/// A custom floating action button for starting new chats
///
/// This widget provides animated options for creating either a one-to-one chat
/// or a group chat with smooth animations and visual feedback.
class DashboardViewAnimatedChatButton extends StatefulWidget {
  const DashboardViewAnimatedChatButton({super.key});

  @override
  State<DashboardViewAnimatedChatButton> createState() => _DashboardViewAnimatedChatButtonState();
}

class _DashboardViewAnimatedChatButtonState extends State<DashboardViewAnimatedChatButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _rotationAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _slidePrivateChatAnimation;
  late final Animation<double> _slideGroupChatAnimation;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 250));

    // Main button animations
    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.375).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOutCubic),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    // Use double values for direct positioning
    _slidePrivateChatAnimation = Tween<double>(begin: 0, end: 80).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _slideGroupChatAnimation = Tween<double>(begin: 0, end: 160)
        .animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  // Create a fresh StreamUserListController for the new chat view
  StreamUserListController _createUserListController() {
    final client = StreamChat.of(context).client;
    final currentUser = client.state.currentUser;

    if (currentUser == null) {
      throw Exception('Cannot create user list controller: No authenticated user found');
    }

    return StreamUserListController(
      client: client,
      limit: 25,
      filter: Filter.and([Filter.notEqual('id', currentUser.id)]),
      sort: [const SortOption('name', direction: 1)],
    );
  }

  void _navigateToCreateChat() {
    // Create a fresh controller just for this navigation
    final client = StreamChat.of(context).client;
    final currentUser = client.state.currentUser;

    if (currentUser == null) return;

    final controller = StreamUserListController(
      client: client,
      limit: 25,
      filter: Filter.and([Filter.notEqual('id', currentUser.id)]),
      sort: [const SortOption('name', direction: 1)],
    );

    context.go(
      RouterEnum.createChatView.routeName,
      extra: {
        'userListController': controller,
        'isCreateNewChatPageForCreatingGroup': true,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return _buildMainButton();
  }

  Widget _buildMainButton() {
    return Material(
      color: transparent,
      elevation: 6,
      shadowColor: customOrangeColor.withValues(alpha: 0.3),
      shape: const CircleBorder(),
      child: Container(
        width: 64,
        height: 64,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [
              buttonGradientActiveStart,
              buttonGradientActiveEnd,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          splashColor: whiteWithOpacity30,
          highlightColor: transparent,
          onTap: _navigateToCreateChat,
          child: const Center(
            child: Icon(Icons.add_rounded, color: white, size: 32),
          ),
        ),
      ),
    );
  }
}
