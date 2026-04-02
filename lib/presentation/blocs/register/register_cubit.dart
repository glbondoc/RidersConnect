import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/core/interfaces/i_auth_repository.dart';
import 'package:flutter_social_chat/presentation/blocs/register/register_state.dart';
import 'package:fpdart/fpdart.dart';

class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit(this._authRepository) : super(RegisterState.initial());

  final IAuthRepository _authRepository;

  void nameChanged(String name) {
    emit(state.copyWith(
      name: name,
      authFailureOrSuccessOption: none(),
    ),);
  }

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

  Future<void> registerWithCredentials() async {
    if (state.name.isEmpty || state.username.isEmpty || state.password.isEmpty) return;

    emit(state.copyWith(
      isInProgress: true,
      authFailureOrSuccessOption: none(),
    ),);

    final result = await _authRepository.registerWithUsernameAndPassword(
      name: state.name,
      username: state.username,
      password: state.password,
    );

    emit(state.copyWith(
      isInProgress: false,
      authFailureOrSuccessOption: some(result),
    ),);
  }

  void reset() {
    emit(RegisterState.initial());
  }
}
