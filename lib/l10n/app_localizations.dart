import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
  ];

  String get appName;
  String get signIn;
  String get loadingChats;
  String get connectionFailed;
  String get verification;
  String get serverError;
  String get tooManyRequests;
  String get deviceNotSupported;
  String get smsTimeout;
  String get sessionExpired;
  String get invalidVerificationCode;
  String get verifyCode;
  String get resendCode;
  String get codeResent;
  String get confirmation;
  String get confirmationInfo;
  String get signInWithPhoneNumber;
  String get smsInformationMessage;
  String get continueText;
  String get phoneNumber;
  String get phoneNumberRequired;
  String get invalidPhoneNumber;
  String get accountActivity;
  String get activeStatus;
  String get accountStatus;
  String get restrictedStatus;
  String get normalStatus;
  String get signOut;
  String get signOutConfirmation;
  String get cancel;
  String get loadingProfile;
  String get accountDetails;
  String get createdAtText;
  String get regularUser;
  String get contactInformation;
  String get userId;
  String get welcomeToSocialChat;
  String get letsSetupYourProfile;
  String get addYourDetails;
  String get username;
  String get usernameValidationMessage;
  String get userNameCanNotBeLongerThanTwentyCharacters;
  String get userNameCanNotBeShorterThanThreeCharacters;
  String get invalidUsername;
  String get createYourProfile;
  String get profilePhotoAdded;
  String get animatedText1;
  String get animatedText2;
  String get animatedText3;
  String get animatedText4;
  String get tips;
  String get startingUp;
  String get accountVerified;
  String get verifyingAccount;
  String get takingToChats;
  String get appTagline;
  String get justAMoment;
  String get selectUserToChat;
  String get usersSelected;
  String get readyToCreateGroup;
  String get noUsersFound;
  String get failedToLoadUsers;
  String get deselectUser;
  String get enough;
  String get min2Required;
  String get creatingGroup;
  String get startingChat;
  String get startGroupChat;
  String get chatButtonDisabled;
  String get startPrivateChat;
  String get selectUsersAndNameGroup;
  String get groupNameCannotBeEmpty;
  String get atLeast3CharactersRequired;
  String get maximum20CharactersAllowed;
  String get groupName;
  String get enterInspiringGroupName;
  String get unnamedGroup;
  String get online;
  String get sendMessageToStartConversation;
  String get searchSomeone;
  String get beDeepIntoTheConversation;
  String get attachment;
  String get somethingWentWrong;
  String get retry;
  String get dashboard;
  String get yourMessages;
  String get tapToChat;
  String get newLabel;
  String get connectingToChat;
  String get groupChatOption;
  String get privateChatOption;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(
      lookupAppLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". '
    'This is likely an issue with the localizations generation tool.',
  );
}