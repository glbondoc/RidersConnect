import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_social_chat/core/constants/enums/chat_failure_enum.dart';
import 'package:flutter_social_chat/core/interfaces/i_chat_repository.dart';
import 'package:flutter_social_chat/data/extensions/auth/database_extensions.dart';
import 'package:flutter_social_chat/presentation/blocs/auth_session/auth_session_cubit.dart';
import 'package:flutter_social_chat/presentation/blocs/chat_management/chat_management_state.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';

class ChatManagementCubit extends Cubit<ChatManagementState> {
  final String randomGroupProfilePhoto = 'https://picsum.photos/200/300';

  final IChatRepository _chatRepository;
  final FirebaseFirestore _firebaseFirestore;
  final AuthSessionCubit _authCubit;

  StreamSubscription<List<Channel>>? _currentUserChannelsSubscription;

  ChatManagementCubit(
      this._chatRepository,
      this._firebaseFirestore,
      this._authCubit,
      ) : super(ChatManagementState.empty()) {
    _subscribeToChannels();
  }

  @override
  Future<void> close() async {
    await _cancelSubscriptions();
    await super.close();
  }

  void _subscribeToChannels() {
    _currentUserChannelsSubscription?.cancel();
    _currentUserChannelsSubscription =
        _chatRepository.channelsThatTheUserIsIncluded.listen(
          _listenCurrentUserChannelsChangeStream,
        );
  }

  Future<void> _cancelSubscriptions() async {
    await _currentUserChannelsSubscription?.cancel();
    _currentUserChannelsSubscription = null;
  }

  Future<void> _listenCurrentUserChannelsChangeStream(
      List<Channel> currentUserChannels,
      ) async {
    emit(state.copyWith(currentUserChannels: currentUserChannels));
  }

  Future<void> reset() async {
    emit(
      state.copyWith(
        isInProgress: false,
        isChannelCreated: false,
        isCapturedPhotoSent: false,
        listOfSelectedUsers: <User>{},
        listOfSelectedUserIDs: <String>{},
        channelName: '',
        activatedChannel: null,
        error: null,
      ),
    );
  }

  Future<void> resetAndDispose() async {
    await _cancelSubscriptions();
    emit(ChatManagementState.empty());
  }

  void channelNameChanged({required String channelName}) {
    emit(
      state.copyWith(
        channelName: channelName,
        isChannelNameValid: channelName.trim().isNotEmpty,
      ),
    );
  }

  void validateChannelName({required bool isChannelNameValid}) {
    emit(state.copyWith(isChannelNameValid: isChannelNameValid));
  }

  Future<void> createNewChannel({
    required bool isCreateNewChatPageForCreatingGroup,
  }) async {
    if (state.isInProgress) return;

    if (state.listOfSelectedUserIDs.isEmpty) {
      emit(state.copyWith(error: ChatFailureEnum.channelCreateFailure));
      return;
    }

    String channelImageUrl = '';
    String channelName = state.channelName.trim();
    final listOfMemberIDs = <String>{...state.listOfSelectedUserIDs};

    final currentUserId = _authCubit.state.authUser.id;
    if (!listOfMemberIDs.contains(currentUserId)) {
      listOfMemberIDs.add(currentUserId);
    }

    final hasEnoughMembers = listOfMemberIDs.length >= 2;

    if (isCreateNewChatPageForCreatingGroup && channelName.isEmpty) {
      channelName = 'Group Chat';
    }

    if (!hasEnoughMembers) {
      emit(state.copyWith(error: ChatFailureEnum.channelCreateFailure));
      return;
    }

    emit(
      state.copyWith(
        isInProgress: true,
        isChannelCreated: false,
        activatedChannel: null,
        error: null,
      ),
    );

    try {
      if (isCreateNewChatPageForCreatingGroup) {
        channelImageUrl = randomGroupProfilePhoto;
      } else if (listOfMemberIDs.length == 2) {
        final selectedUserId = listOfMemberIDs
            .where((memberID) => memberID != currentUserId)
            .first;

        try {
          final selectedUserFromFirestore =
          await _firebaseFirestore.userDocument(userId: selectedUserId);
          final getSelectedUserDataFromFirestore =
          await selectedUserFromFirestore.get();
          final selectedUserData =
          getSelectedUserDataFromFirestore.data() as Map<String, dynamic>?;

          if (selectedUserData != null) {
            channelName = selectedUserData['displayName'] ??
                selectedUserData['userName'] ??
                'Chat';
            channelImageUrl =
                selectedUserData['photoUrl'] ?? randomGroupProfilePhoto;
          } else {
            channelName = 'Chat';
            channelImageUrl = randomGroupProfilePhoto;
          }
        } catch (_) {
          channelName = 'Chat';
          channelImageUrl = randomGroupProfilePhoto;
        }
      }

      final result = await _chatRepository.createNewChannel(
        listOfMemberIDs: listOfMemberIDs.toList(),
        channelName: channelName,
        channelImageUrl: channelImageUrl,
      );

      result.fold(
            (failure) => emit(
          state.copyWith(
            isInProgress: false,
            isChannelCreated: false,
            error: failure,
          ),
        ),
            (channel) => emit(
          state.copyWith(
            isInProgress: false,
            isChannelCreated: true,
            activatedChannel: channel,
            listOfSelectedUsers: <User>{},
            listOfSelectedUserIDs: <String>{},
            channelName: '',
            isChannelNameValid: false,
            error: null,
          ),
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isInProgress: false,
          isChannelCreated: false,
          error: ChatFailureEnum.channelCreateFailure,
        ),
      );
    }
  }

  Future<void> startPrivateChat(String targetUserId) async {
    if (state.isInProgress) return;

    emit(
      state.copyWith(
        isInProgress: true,
        error: null,
        isChannelCreated: false,
        activatedChannel: null,
      ),
    );

    try {
      final result = await _chatRepository.getOrCreatePrivateChannel(
        targetUserId: targetUserId,
      );

      result.fold(
            (failure) => emit(
          state.copyWith(
            isInProgress: false,
            isChannelCreated: false,
            error: failure,
          ),
        ),
            (channel) => emit(
          state.copyWith(
            isInProgress: false,
            isChannelCreated: true,
            activatedChannel: channel,
            error: null,
          ),
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isInProgress: false,
          isChannelCreated: false,
          error: ChatFailureEnum.channelCreateFailure,
        ),
      );
    }
  }

  Future<void> joinChannel({required String channelId}) async {
    if (state.isInProgress) return;

    emit(state.copyWith(isInProgress: true, error: null));

    try {
      final currentUserId = _authCubit.state.authUser.id;
      final result = await _chatRepository.addMemberToChannel(
        channelId: channelId,
        userId: currentUserId,
      );

      result.fold(
            (failure) => emit(
          state.copyWith(
            isInProgress: false,
            error: failure,
          ),
        ),
            (_) => emit(
          state.copyWith(
            isInProgress: false,
            error: null,
          ),
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isInProgress: false,
          error: ChatFailureEnum.channelCreateFailure,
        ),
      );
    }
  }

  void toggleUserSelectionById(String userId, {bool isGroup = false}) {
    final listOfSelectedUserIDs = <String>{...state.listOfSelectedUserIDs};

    if (listOfSelectedUserIDs.contains(userId)) {
      listOfSelectedUserIDs.remove(userId);
    } else {
      if (!isGroup) {
        listOfSelectedUserIDs.clear();
      }
      listOfSelectedUserIDs.add(userId);
    }

    emit(state.copyWith(listOfSelectedUserIDs: listOfSelectedUserIDs));
  }

  void selectUserWhenCreatingAGroup({
    required User user,
    required bool isCreateNewChatPageForCreatingGroup,
  }) {
    final listOfSelectedUserIDs = <String>{...state.listOfSelectedUserIDs};
    final listOfSelectedUsers = <User>{...state.listOfSelectedUsers};

    final isUserAlreadySelected = listOfSelectedUserIDs.contains(user.id);

    if (isUserAlreadySelected) {
      listOfSelectedUserIDs.remove(user.id);
      listOfSelectedUsers.removeWhere((u) => u.id == user.id);
    } else {
      if (!isCreateNewChatPageForCreatingGroup) {
        listOfSelectedUserIDs.clear();
        listOfSelectedUsers.clear();
      }

      listOfSelectedUserIDs.add(user.id);
      listOfSelectedUsers.add(user);
    }

    emit(
      state.copyWith(
        listOfSelectedUserIDs: listOfSelectedUserIDs,
        listOfSelectedUsers: listOfSelectedUsers,
      ),
    );
  }

  void selectUserToSendCapturedPhoto({
    required User user,
    required int userIndex,
  }) {
    final listOfSelectedUserIDs = <String>{...state.listOfSelectedUserIDs};
    if (listOfSelectedUserIDs.isEmpty) {
      listOfSelectedUserIDs.add(user.id);
    }

    emit(
      state.copyWith(
        listOfSelectedUserIDs: listOfSelectedUserIDs,
        userIndex: userIndex,
      ),
    );
  }

  void removeUserToSendCapturedPhoto({required User user}) {
    final listOfSelectedUserIDs = <String>{...state.listOfSelectedUserIDs};
    listOfSelectedUserIDs.remove(user.id);

    emit(
      state.copyWith(
        listOfSelectedUserIDs: listOfSelectedUserIDs,
        userIndex: 0,
      ),
    );
  }

  Future<void> sendCapturedPhotoToSelectedUsers({
    required String pathOfTheTakenPhoto,
    required int sizeOfTheTakenPhoto,
  }) async {
    if (state.isInProgress) return;

    emit(state.copyWith(isInProgress: true));

    final channelId = state.currentUserChannels[state.userIndex].id;
    if (channelId == null) {
      emit(
        state.copyWith(
          isInProgress: false,
          isCapturedPhotoSent: false,
          error: ChatFailureEnum.channelCreateFailure,
        ),
      );
      return;
    }

    await Future.delayed(const Duration(seconds: 1));

    final result = await _chatRepository.sendPhotoAsMessageToTheSelectedUser(
      channelId: channelId,
      pathOfTheTakenPhoto: pathOfTheTakenPhoto,
      sizeOfTheTakenPhoto: sizeOfTheTakenPhoto,
    );

    result.fold(
          (failure) => emit(
        state.copyWith(
          isInProgress: false,
          isCapturedPhotoSent: false,
          error: failure,
        ),
      ),
          (_) => emit(
        state.copyWith(
          isInProgress: false,
          isCapturedPhotoSent: true,
          error: null,
        ),
      ),
    );
  }

  bool searchInsideExistingChannels({
    required List<Channel> listOfChannels,
    required String searchedText,
    required int index,
    required int lengthOfTheChannelMembers,
    required User oneToOneChatMember,
  }) {
    if (searchedText.isEmpty) {
      return true;
    }

    final editedSearchedText = searchedText.toLowerCase().trim();

    if (index < 0 || index >= listOfChannels.length) {
      return false;
    }

    final channel = listOfChannels[index];

    if (lengthOfTheChannelMembers == 2) {
      return oneToOneChatMember.name.toLowerCase().trim().contains(
        editedSearchedText,
      );
    } else {
      final channelName = channel.name ?? '';
      return channelName.toLowerCase().trim().contains(editedSearchedText);
    }
  }
}
