import 'package:flutter_social_chat/core/constants/enums/auth_failure_enum.dart';
import 'package:fpdart/fpdart.dart';

class LoginState {
  const LoginState({
    required this.username,
    required this.password,
    required this.isInProgress,
    required this.authFailureOrSuccessOption,
  });

  final String username;
  final String password;
  final bool isInProgress;
  final Option<Either<AuthFailureEnum, Unit>> authFailureOrSuccessOption;

  factory LoginState.initial() => LoginState(
        username: '',
        password: '',
        isInProgress: false,
        authFailureOrSuccessOption: none(),
      );

  LoginState copyWith({
    String? username,
    String? password,
    bool? isInProgress,
    Option<Either<AuthFailureEnum, Unit>>? authFailureOrSuccessOption,
  }) {
    return LoginState(
      username: username ?? this.username,
      password: password ?? this.password,
      isInProgress: isInProgress ?? this.isInProgress,
      authFailureOrSuccessOption: authFailureOrSuccessOption ?? this.authFailureOrSuccessOption,
    );
  }
}
