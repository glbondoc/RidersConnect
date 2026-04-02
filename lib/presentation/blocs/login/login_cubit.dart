import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/core/interfaces/i_auth_repository.dart';
import 'package:flutter_social_chat/presentation/blocs/login/login_state.dart';
import 'package:fpdart/fpdart.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._authRepository) : super(LoginState.initial());

  final IAuthRepository _authRepository;

  void usernameChanged(String username) {
    emit(state.copyWith(
      username: username,
      authFailureOrSuccessOption: none(),
    ),);
  }

  void passwordChanged(String password) {
    emit(state.copyWith(
      password: password,
      authFailureOrSuccessOption: none(),
    ),);
  }

  Future<void> loginWithCredentials() async {
    if (state.username.isEmpty || state.password.isEmpty) return;

    emit(state.copyWith(
      isInProgress: true,
      authFailureOrSuccessOption: none(),
    ),);

    final result = await _authRepository.signInWithUsernameAndPassword(
      username: state.username,
      password: state.password,
    );

    emit(state.copyWith(
      isInProgress: false,
      authFailureOrSuccessOption: some(result),
    ),);
  }

  void reset() {
    emit(LoginState.initial());
  }
}
