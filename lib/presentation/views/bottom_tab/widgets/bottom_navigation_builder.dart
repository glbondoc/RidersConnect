import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_social_chat/presentation/design_system/colors.dart';
import 'package:flutter_social_chat/core/constants/enums/router_enum.dart';
import 'package:go_router/go_router.dart';

/// Builds the bottom navigation bar for the main app UI
///
/// Features:
/// - Shows the current selected tab with visual indication
/// - Handles navigation between tabs using GoRouter
/// - Properly styled with app design system components
Widget bottomNavigationBuilder(BuildContext context) {
  final int currentIndex = _calculateSelectedIndex(context);

  return Container(
    decoration: BoxDecoration(
      color: white,
      boxShadow: [
        BoxShadow(
          color: customGreyColor300.withValues(alpha: 0.5),
          blurRadius: 10,
          offset: const Offset(0, -1),
        ),
      ],
    ),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(
              context: context,
              icon: Icons.chat_bubble_outline_rounded,
              activeIcon: Icons.chat_bubble_rounded,
              label: 'Home',
              isSelected: currentIndex == 0,
              onTap: () => _onItemTapped(0, context),
            ),
            _buildNavItem(
              context: context,
              icon: Icons.place_outlined,
              activeIcon: Icons.place_rounded,
              label: 'Tarlac Spots',
              isSelected: currentIndex == 1,
              onTap: () => _onItemTapped(1, context),
            ),
            _buildNavItem(
              context: context,
              icon: Icons.person_outline_rounded,
              activeIcon: Icons.person_rounded,
              label: 'You',
              isSelected: currentIndex == 2,
              onTap: () => _onItemTapped(2, context),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Builds an individual navigation item
///
/// Displays an icon with a text label below it
Widget _buildNavItem({
  required BuildContext context,
  required IconData icon,
  required IconData activeIcon,
  required String label,
  required bool isSelected,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    highlightColor: transparent,
    splashColor: transparent,
    borderRadius: BorderRadius.circular(12),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 90,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSelected ? activeIcon : icon,
            color: isSelected ? customIndigoColor : customGreyColor600,
            size: 28,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? customIndigoColor : customGreyColor600,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ),
  );
}

/// Calculates which tab is currently selected based on the current route
int _calculateSelectedIndex(BuildContext context) {
  final String location = GoRouterState.of(context).uri.toString();

  if (location == RouterEnum.dashboardView.routeName) {
    return 0;
  }
  if (location == RouterEnum.tarlacSpotsView.routeName) {
    return 1;
  }
  if (location == RouterEnum.profileView.routeName) {
    return 2;
  }
  return 0;
}

/// Handles navigation when a tab is tapped
void _onItemTapped(int index, BuildContext context) {
  switch (index) {
    case 0:
      GoRouter.of(context).go(RouterEnum.dashboardView.routeName);
      break;
    case 1:
      GoRouter.of(context).go(RouterEnum.tarlacSpotsView.routeName);
      break;
    case 2:
      GoRouter.of(context).go(RouterEnum.profileView.routeName);
      break;
  }
}
