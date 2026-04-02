import 'dart:async';

import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:flutter_social_chat/core/interfaces/i_auth_repository.dart';
import 'package:flutter_social_chat/core/interfaces/i_chat_repository.dart';
import 'package:flutter_social_chat/domain/models/auth/auth_user_model.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_state.dart';
import 'package:flutter_social_chat/core/di/dependency_injector.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';

class AuthSessionCubit extends HydratedCubit<AuthSessionState> {
  AuthSessionCubit({
    required IAuthRepository authRepository,
    required IChatRepository chatRepository,
  })  : _authRepository = authRepository,
        _chatRepository = chatRepository,
        super(AuthSessionState.empty()) {
    _subscribeToAuthChanges();
  }

  final IAuthRepository _authRepository;
  final IChatRepository _chatRepository;
  StreamSubscription<AuthUserModel>? _authUserSubscription;

  bool _isConnecting = false;

  void _subscribeToAuthChanges() {
    _authUserSubscription?.cancel();
    _authUserSubscription = _authRepository.authStateChanges.listen(_handleAuthStateChanges);
  }

  @override
  Future<void> close() async {
    await _authUserSubscription?.cancel();
    _authUserSubscription = null;
    await super.close();
  }

  Future<void> signOut() async {
    if (state.isInProgress) return;

    emit(state.copyWith(isInProgress: true, hasError: false));

    try {
      await _chatRepository.disconnectUser();
      await _authRepository.signOut();

      await _cleanupSubscriptions();
      _resetToSignedOutState();
      await _clearPersistedData();
      _subscribeToAuthChanges();
    } catch (e) {
      _resetToSignedOutState(hasError: true);
      _subscribeToAuthChanges();
    }
  }

  Future<void> _cleanupSubscriptions() async {
    await _authUserSubscription?.cancel();
    _authUserSubscription = null;
  }

  void _resetToSignedOutState({bool hasError = false}) {
    emit(
      AuthSessionState.empty().copyWith(
        isInProgress: false,
        isUserCheckedFromAuthService: true,
        hasError: hasError,
      ),
    );
  }

  Future<void> _clearPersistedData() async {
    try {
      await HydratedBloc.storage.delete(storageToken);
    } catch (_) {}
  }

  Future<void> _handleAuthStateChanges(AuthUserModel authUser) async {
    emit(
      state.copyWith(
        isInProgress: true,
        authUser: authUser,
        isUserCheckedFromAuthService: true,
        hasError: false,
      ),
    );

    if (authUser == AuthUserModel.empty()) {
      emit(
        state.copyWith(
          isInProgress: false,
          hasError: false,
        ),
      );
      return;
    }

    final isConnected = await _isStreamChatAlreadyConnected();

    if (isConnected) {
      emit(
        state.copyWith(
          authUser: authUser,
          isInProgress: false,
          hasError: false,
        ),
      );
      return;
    }

    await _connectToChatService(authUser);
  }

  Future<void> _connectToChatService(AuthUserModel authUser) async {
    if (_isConnecting) return;

    _isConnecting = true;

    try {
      final result = await _chatRepository.connectTheCurrentUser();

      await result.fold(
            (failure) async {
          await _retryConnectToChatService(authUser);
        },
            (_) async {
          emit(
            state.copyWith(
              authUser: authUser,
              isInProgress: false,
              hasError: false,
            ),
          );
        },
      );
    } catch (e) {
      await _retryConnectToChatService(authUser);
    } finally {
      _isConnecting = false;
    }
  }

  Future<void> _retryConnectToChatService(AuthUserModel authUser) async {
    try {
      await Future.delayed(const Duration(seconds: 1));

      final result = await _chatRepository.connectTheCurrentUser();

      result.fold(
            (failure) {
          emit(
            state.copyWith(
              authUser: authUser,
              isInProgress: false,
              hasError: true,
            ),
          );
        },
            (_) {
          emit(
            state.copyWith(
              authUser: authUser,
              isInProgress: false,
              hasError: false,
            ),
          );
        },
      );
    } catch (e) {
      emit(
        state.copyWith(
          authUser: authUser,
          isInProgress: false,
          hasError: true,
        ),
      );
    }
  }

  Future<void> reconnectToChatService() async {
    if (!state.isLoggedIn) return;
    if (_isConnecting) return;

    _isConnecting = true;

    try {
      if (await _isStreamChatAlreadyConnected()) {
        emit(state.copyWith(isInProgress: false, hasError: false));
        _isConnecting = false;
        return;
      }

      emit(state.copyWith(isInProgress: true, hasError: false));

      final result = await _chatRepository.connectTheCurrentUser();

      result.fold(
            (failure) {
          if (_isAlreadyConnectingError(failure)) {
            emit(state.copyWith(isInProgress: false, hasError: false));
          } else {
            emit(state.copyWith(isInProgress: false, hasError: true));
          }
        },
            (_) {
          emit(state.copyWith(isInProgress: false, hasError: false));
        },
      );
    } catch (e) {
      emit(state.copyWith(isInProgress: false, hasError: true));
    } finally {
      _isConnecting = false;
    }
  }

  Future<bool> _isStreamChatAlreadyConnected() async {
    try {
      final client = getIt<StreamChatClient>();
      return client.state.currentUser != null;
    } catch (e) {
      return false;
    }
  }

  bool _isAlreadyConnectingError(Object failure) {
    return failure.toString().contains('User already getting connected');
  }

  Future<void> sendFriendRequest(String targetUserId) async {
    if (state.isInProgress) return;

    emit(state.copyWith(isInProgress: true, hasError: false));

    final result = await _authRepository.sendFriendRequest(targetUserId);

    result.fold(
          (failure) => emit(
        state.copyWith(
          isInProgress: false,
          hasError: true,
        ),
      ),
          (_) => emit(
        state.copyWith(
          isInProgress: false,
          hasError: false,
        ),
      ),
    );
  }

  Future<void> acceptFriendRequest(String requesterId) async {
    if (state.isInProgress) return;

    emit(state.copyWith(isInProgress: true, hasError: false));

    final result = await _authRepository.acceptFriendRequest(requesterId);

    result.fold(
          (failure) => emit(
        state.copyWith(
          isInProgress: false,
          hasError: true,
        ),
      ),
          (_) => emit(
        state.copyWith(
          isInProgress: false,
          hasError: false,
        ),
      ),
    );
  }

  Future<void> declineFriendRequest(String requesterId) async {
    if (state.isInProgress) return;

    emit(state.copyWith(isInProgress: true, hasError: false));

    final result = await _authRepository.declineFriendRequest(requesterId);

    result.fold(
          (failure) => emit(
        state.copyWith(
          isInProgress: false,
          hasError: true,
        ),
      ),
          (_) => emit(
        state.copyWith(
          isInProgress: false,
          hasError: false,
        ),
      ),
    );
  }

  Future<void> removeFriend(String friendId) async {
    if (state.isInProgress) return;

    emit(state.copyWith(isInProgress: true, hasError: false));

    final result = await _authRepository.removeFriend(friendId);

    result.fold(
          (failure) => emit(
        state.copyWith(
          isInProgress: false,
          hasError: true,
        ),
      ),
          (_) => emit(
        state.copyWith(
          isInProgress: false,
          hasError: false,
        ),
      ),
    );
  }

  void changeUserName({required String userName}) {
    if (userName.isEmpty) return;

    emit(
      state.copyWith(
        authUser: state.authUser.copyWith(userName: userName),
      ),
    );
  }

  Future<void> completeProfileSetup(Future<String> getProfilePhotoUrl) async {
    emit(state.copyWith(isInProgress: true, hasError: false));

    try {
      final userProfilePhotoUrl = await getProfilePhotoUrl;

      if (userProfilePhotoUrl.isEmpty) {
        emit(state.copyWith(isInProgress: false, hasError: false));
        return;
      }

      emit(
        state.copyWith(
          isInProgress: false,
          hasError: false,
          authUser: state.authUser.copyWith(
            photoUrl: userProfilePhotoUrl,
            isOnboardingCompleted: true,
          ),
        ),
      );
    } catch (e) {
      emit(state.copyWith(isInProgress: false, hasError: true));
    }
  }

  @override
  Map<String, dynamic> toJson(AuthSessionState state) {
    return {
      'authUser': state.authUser.toJson(),
      'isUserCheckedFromAuthService': state.isUserCheckedFromAuthService,
    };
  }

  @override
  AuthSessionState? fromJson(Map<String, dynamic> json) {
    try {
      final cachedState = AuthSessionState.empty().copyWith(
        authUser: AuthUserModel.fromJson(json['authUser'] as Map<String, dynamic>),
        isUserCheckedFromAuthService: json['isUserCheckedFromAuthService'] as bool? ?? false,
      );

      if (cachedState.isLoggedIn) {
        _verifyUserSession(cachedState);
      }

      return cachedState;
    } catch (e) {
      return AuthSessionState.empty();
    }
  }

  void _verifyUserSession(AuthSessionState cachedState) {
    _authRepository.getSignedInUser().then((userOption) {
      userOption.fold(
            () => emit(AuthSessionState.empty().copyWith(isUserCheckedFromAuthService: true)),
            (latestUserData) => emit(
          cachedState.copyWith(
            authUser: latestUserData,
            hasError: false,
          ),
        ),
      );
    });
  }
}
