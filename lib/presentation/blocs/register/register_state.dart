import 'package:flutter_social_chat/core/constants/enums/auth_failure_enum.dart';
import 'package:fpdart/fpdart.dart';

class RegisterState {
  const RegisterState({
    required this.name,
    required this.username,
    required this.password,
    required this.isInProgress,
    required this.authFailureOrSuccessOption,
  });

  final String name;
  final String username;
  final String password;
  final bool isInProgress;
  final Option<Either<AuthFailureEnum, Unit>> authFailureOrSuccessOption;

  factory RegisterState.initial() => RegisterState(
        name: '',
        username: '',
        password: '',
        isInProgress: false,
        authFailureOrSuccessOption: none(),
      );

  RegisterState copyWith({
    String? name,
    String? username,
    String? password,
    bool? isInProgress,
    Option<Either<AuthFailureEnum, Unit>>? authFailureOrSuccessOption,
  }) {
    return RegisterState(
      name: name ?? this.name,
      username: username ?? this.username,
      password: password ?? this.password,
      isInProgress: isInProgress ?? this.isInProgress,
      authFailureOrSuccessOption: authFailureOrSuccessOption ?? this.authFailureOrSuccessOption,
    );
  }
}
