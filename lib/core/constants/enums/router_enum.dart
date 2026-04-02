enum RouterEnum {
  splashView('/'),
  dashboardView('/dashboard_view'),
  profileView('/profile_view'),
  chatView('/chat_view'),
  signInView('/sign_in_view'),
  signUpView('/sign_up_view'),
  smsVerificationView('/sms_verification_view'),
  createChatView('/create_chat_view'),
  onboardingView('/onboarding_view'),
  tarlacSpotsView('/tarlac_spots_view'),
  userSearchView('/user_search_view'),
  channelInfoView('/channel_info_view'),
  friendRequestsView('/friend_requests_view');

  final String routeName;

  const RouterEnum(this.routeName);

  static String get initialLocation => RouterEnum.splashView.routeName;
}
