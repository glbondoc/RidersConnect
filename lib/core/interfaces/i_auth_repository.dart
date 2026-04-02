import 'package:flutter_social_chat/core/constants/enums/auth_failure_enum.dart';
import 'package:flutter_social_chat/domain/models/auth/auth_user_model.dart';
import 'package:fpdart/fpdart.dart';

abstract class IAuthRepository {
  Stream<AuthUserModel> get authStateChanges;

  Future<Option<AuthUserModel>> getSignedInUser();

  Future<void> signOut();

  Future<Either<AuthFailureEnum, Unit>> signInWithUsernameAndPassword({
    required String username,
    required String password,
  });

  Future<Either<AuthFailureEnum, Unit>> registerWithUsernameAndPassword({
    required String name,
    required String username,
    required String password,
  });

  Future<void> updateDisplayName({required String displayName});

  Future<void> updatePhotoURL({required String photoURL});
  
  Future<void> updateUserProfile({
    String? displayName,
    String? photoURL,
    bool? isOnboardingCompleted,
  });

  Future<Either<AuthFailureEnum, List<AuthUserModel>>> searchUsersByUsername(String query);

  Future<Either<AuthFailureEnum, Unit>> sendFriendRequest(String targetUserId);
  Future<Either<AuthFailureEnum, Unit>> acceptFriendRequest(String requesterId);
  Future<Either<AuthFailureEnum, Unit>> declineFriendRequest(String requesterId);
  Future<Either<AuthFailureEnum, Unit>> removeFriend(String friendId);
  Future<Either<AuthFailureEnum, List<AuthUserModel>>> getUsersByIds(List<String> userIds);
}
