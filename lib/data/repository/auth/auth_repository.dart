import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_social_chat/core/constants/enums/auth_failure_enum.dart';
import 'package:flutter_social_chat/domain/models/auth/auth_user_model.dart';
import 'package:flutter_social_chat/core/interfaces/i_auth_repository.dart';
import 'package:flutter_social_chat/data/extensions/auth/auth_user_extensions.dart';
import 'package:fpdart/fpdart.dart';

class AuthRepository implements IAuthRepository {
  AuthRepository(this._firebaseAuth, this._firestore);

  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  @override
  Stream<AuthUserModel> get authStateChanges {
    return _firebaseAuth.authStateChanges().asyncExpand((user) {
      if (user == null) {
        return Stream.value(AuthUserModel.empty());
      }

      final baseUserModel = user.toDomain();

      return _firestore.collection('users').doc(user.uid).snapshots().map((
          snapshot,
          ) {
        if (snapshot.exists) {
          final userData = snapshot.data();

          final bool isOnboardingCompleted =
              userData?['isOnboardingCompleted'] as bool? ?? false;
          final List<String> friends =
              (userData?['friends'] as List<dynamic>?)
                  ?.map((e) => e as String)
                  .toList() ??
                  const [];
          final List<String> friendRequests =
              (userData?['friendRequests'] as List<dynamic>?)
                  ?.map((e) => e as String)
                  .toList() ??
                  const [];

          return baseUserModel.copyWith(
            isOnboardingCompleted: isOnboardingCompleted,
            friends: friends,
            friendRequests: friendRequests,
            userName: userData?['userName'] as String?,
            photoUrl: userData?['photoUrl'] as String?,
          );
        }

        return baseUserModel;
      });
    });
  }

  @override
  Future<Option<AuthUserModel>> getSignedInUser() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return none();

    try {
      final baseUserModel = user.toDomain();
      final userDoc = await _firestore.collection('users').doc(user.uid).get();

      if (userDoc.exists) {
        final userData = userDoc.data();

        final bool isOnboardingCompleted =
            userData?['isOnboardingCompleted'] as bool? ?? false;
        final List<String> friends =
            (userData?['friends'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
                const [];
        final List<String> friendRequests =
            (userData?['friendRequests'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
                const [];

        return some(
          baseUserModel.copyWith(
            isOnboardingCompleted: isOnboardingCompleted,
            friends: friends,
            friendRequests: friendRequests,
            userName: userData?['userName'] as String?,
            photoUrl: userData?['photoUrl'] as String?,
          ),
        );
      }

      return some(baseUserModel);
    } catch (e) {
      debugPrint('Error getting signed in user data: $e');
      return optionOf(user.toDomain());
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      debugPrint('Error signing out: $e');
    }
  }

  String _synthesizeEmail(String username) {
    final cleanUsername = username.trim().toLowerCase();
    return '$cleanUsername@fluttersocialchat.com';
  }

  String _extractUsernameFromEmail(String? email) {
    if (email == null || email.trim().isEmpty) {
      return 'user';
    }

    final normalized = email.trim().toLowerCase();
    if (normalized.contains('@')) {
      return normalized.split('@').first;
    }

    return normalized;
  }

  Map<String, dynamic> _defaultUserDoc({
    required String uid,
    String? email,
    String? displayName,
    String? username,
    bool isOnboardingCompleted = true,
  }) {
    final resolvedUsername =
    (username?.trim().isNotEmpty == true)
        ? username!.trim()
        : _extractUsernameFromEmail(email);

    final resolvedDisplayName =
    (displayName?.trim().isNotEmpty == true)
        ? displayName!.trim()
        : resolvedUsername;

    return {
      'userName': resolvedUsername,
      'displayName': resolvedDisplayName,
      'username_lower': resolvedUsername.toLowerCase(),
      'email': email ?? '',
      'isOnboardingCompleted': isOnboardingCompleted,
      'createdAt': FieldValue.serverTimestamp(),
      'lastLogin': FieldValue.serverTimestamp(),
      'friends': <String>[],
      'friendRequests': <String>[],
    };
  }

  @override
  Future<Either<AuthFailureEnum, Unit>> signInWithUsernameAndPassword({
    required String username,
    required String password,
  }) async {
    try {
      final cleanUsername = username.trim();
      final email = _synthesizeEmail(cleanUsername);

      final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        final userDoc = _firestore.collection('users').doc(user.uid);
        final snapshot = await userDoc.get();
        final existingData = snapshot.data() ?? {};

        final String resolvedDisplayName =
        (existingData['displayName'] as String?)?.trim().isNotEmpty == true
            ? (existingData['displayName'] as String).trim()
            : (user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : cleanUsername);

        final List<dynamic> existingFriends =
            existingData['friends'] as List<dynamic>? ?? [];
        final List<dynamic> existingFriendRequests =
            existingData['friendRequests'] as List<dynamic>? ?? [];

        await userDoc.set({
          'userName': cleanUsername,
          'displayName': resolvedDisplayName,
          'username_lower': cleanUsername.toLowerCase(),
          'email': email,
          'isOnboardingCompleted':
          existingData['isOnboardingCompleted'] as bool? ?? true,
          'lastLogin': FieldValue.serverTimestamp(),
          'friends': existingFriends,
          'friendRequests': existingFriendRequests,
          if (existingData['createdAt'] == null)
            'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      return right(unit);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        return left(AuthFailureEnum.invalidCredentials);
      } else if (e.code == 'operation-not-allowed') {
        return left(AuthFailureEnum.operationNotAllowed);
      }

      debugPrint('Error signing in: ${e.code}');
      return left(AuthFailureEnum.serverError);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        return left(AuthFailureEnum.permissionDenied);
      }

      debugPrint('Firebase error: ${e.code}');
      return left(AuthFailureEnum.serverError);
    } catch (e) {
      debugPrint('Unexpected error signing in: $e');
      return left(AuthFailureEnum.serverError);
    }
  }

  @override
  Future<Either<AuthFailureEnum, Unit>> registerWithUsernameAndPassword({
    required String name,
    required String username,
    required String password,
  }) async {
    try {
      final cleanUsername = username.trim();
      final cleanDisplayName = name.trim();
      final email = _synthesizeEmail(cleanUsername);

      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        final userDoc = _firestore.collection('users').doc(user.uid);

        await userDoc.set({
          'userName': cleanUsername,
          'displayName': cleanDisplayName,
          'username_lower': cleanUsername.toLowerCase(),
          'email': email,
          'isOnboardingCompleted': true,
          'createdAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
          'friends': [],
          'friendRequests': [],
        });

        await user.updateDisplayName(cleanDisplayName);
      }

      return right(unit);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        return left(AuthFailureEnum.usernameAlreadyInUse);
      } else if (e.code == 'weak-password') {
        return left(AuthFailureEnum.weakPassword);
      } else if (e.code == 'operation-not-allowed') {
        return left(AuthFailureEnum.operationNotAllowed);
      }

      debugPrint('Error registering: ${e.code}');
      return left(AuthFailureEnum.serverError);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        return left(AuthFailureEnum.permissionDenied);
      }

      debugPrint('Firebase error: ${e.code}');
      return left(AuthFailureEnum.serverError);
    } catch (e) {
      debugPrint('Unexpected error registering: $e');
      return left(AuthFailureEnum.serverError);
    }
  }

  @override
  Future<void> updateDisplayName({required String displayName}) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return;

    final cleanDisplayName = displayName.trim();

    await user.updateDisplayName(cleanDisplayName);
    await _updateUserDataInFirestore({'displayName': cleanDisplayName});
  }

  @override
  Future<void> updatePhotoURL({required String photoURL}) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return;

    await user.updatePhotoURL(photoURL);
    await _updateUserDataInFirestore({'photoUrl': photoURL});
  }

  @override
  Future<void> updateUserProfile({
    String? displayName,
    String? photoURL,
    bool? isOnboardingCompleted,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return;

    final Map<String, dynamic> firestoreData = {};

    if (displayName != null) {
      final cleanDisplayName = displayName.trim();
      await user.updateDisplayName(cleanDisplayName);
      firestoreData['displayName'] = cleanDisplayName;
    }

    if (photoURL != null) {
      await user.updatePhotoURL(photoURL);
      firestoreData['photoUrl'] = photoURL;
    }

    if (isOnboardingCompleted != null) {
      firestoreData['isOnboardingCompleted'] = isOnboardingCompleted;
    }

    if (firestoreData.isNotEmpty) {
      await _updateUserDataInFirestore(firestoreData);
    }
  }

  Future<void> _updateUserDataInFirestore(Map<String, dynamic> data) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return;

    final userDoc = _firestore.collection('users').doc(user.uid);

    try {
      await _firestore.runTransaction((transaction) async {
        final docSnapshot = await transaction.get(userDoc);

        if (docSnapshot.exists) {
          transaction.set(userDoc, data, SetOptions(merge: true));
        } else {
          final email = user.email ?? '';
          final username = _extractUsernameFromEmail(email);
          final displayName =
          (data['displayName'] as String?)?.trim().isNotEmpty == true
              ? (data['displayName'] as String).trim()
              : (user.displayName?.trim().isNotEmpty == true
              ? user.displayName!.trim()
              : username);

          final completeData = {
            'userName': username,
            'displayName': displayName,
            'username_lower': username.toLowerCase(),
            'email': email,
            'phoneNumber': user.phoneNumber ?? '',
            'isOnboardingCompleted':
            data['isOnboardingCompleted'] as bool? ?? false,
            'createdAt': FieldValue.serverTimestamp(),
            'lastLogin': FieldValue.serverTimestamp(),
            'friends': [],
            'friendRequests': [],
            ...data,
          };

          transaction.set(userDoc, completeData, SetOptions(merge: true));
        }
      });
    } catch (e) {
      debugPrint('Error updating Firestore data: $e');
    }
  }

  @override
  Future<Either<AuthFailureEnum, List<AuthUserModel>>> searchUsersByUsername(
      String query,
      ) async {
    try {
      final lowercaseQuery = query.trim().toLowerCase();
      if (lowercaseQuery.isEmpty) return right([]);

      final currentUserId = _firebaseAuth.currentUser?.uid;

      final querySnapshot = await _firestore
          .collection('users')
          .where('username_lower', isGreaterThanOrEqualTo: lowercaseQuery)
          .where('username_lower', isLessThanOrEqualTo: '$lowercaseQuery\uf8ff')
          .limit(20)
          .get();

      final users = querySnapshot.docs
          .map((doc) {
        final data = doc.data();
        return AuthUserModel(
          id: doc.id,
          phoneNumber: data['phoneNumber'] as String? ?? '',
          isOnboardingCompleted:
          data['isOnboardingCompleted'] as bool? ?? false,
          userName: data['userName'] as String?,
          photoUrl: data['photoUrl'] as String?,
          friends: (data['friends'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
              const [],
          friendRequests: (data['friendRequests'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
              const [],
        );
      })
          .where((user) => user.id != currentUserId)
          .toList();

      return right(users);
    } catch (e) {
      debugPrint('Error searching users: $e');
      return left(AuthFailureEnum.serverError);
    }
  }

  @override
  Future<Either<AuthFailureEnum, Unit>> sendFriendRequest(
      String targetUserId,
      ) async {
    final currentUser = _firebaseAuth.currentUser;
    if (currentUser == null) return left(AuthFailureEnum.serverError);

    if (currentUser.uid == targetUserId) {
      return left(AuthFailureEnum.serverError);
    }

    try {
      final myDoc = _firestore.collection('users').doc(currentUser.uid);
      final targetDoc = _firestore.collection('users').doc(targetUserId);

      await _firestore.runTransaction((transaction) async {
        final mySnapshot = await transaction.get(myDoc);
        final targetSnapshot = await transaction.get(targetDoc);

        final myData = mySnapshot.data() as Map<String, dynamic>? ?? {};
        final targetData = targetSnapshot.data() as Map<String, dynamic>? ?? {};

        final myFriends =
            (myData['friends'] as List?)?.map((e) => e.toString()).toList() ??
                <String>[];
        final targetFriends =
            (targetData['friends'] as List?)?.map((e) => e.toString()).toList() ??
                <String>[];
        final targetFriendRequests =
            (targetData['friendRequests'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
                <String>[];

        if (myFriends.contains(targetUserId) ||
            targetFriends.contains(currentUser.uid)) {
          return;
        }

        if (targetFriendRequests.contains(currentUser.uid)) {
          return;
        }

        if (!mySnapshot.exists) {
          transaction.set(
            myDoc,
            _defaultUserDoc(
              uid: currentUser.uid,
              email: currentUser.email,
              displayName: currentUser.displayName,
            ),
            SetOptions(merge: true),
          );
        }

        if (!targetSnapshot.exists) {
          transaction.set(
            targetDoc,
            _defaultUserDoc(
              uid: targetUserId,
              email: targetData['email'] as String?,
              displayName: targetData['displayName'] as String?,
              username: targetData['userName'] as String?,
              isOnboardingCompleted:
              targetData['isOnboardingCompleted'] as bool? ?? true,
            ),
            SetOptions(merge: true),
          );
        } else {
          transaction.set(
            targetDoc,
            {
              'friends': targetData['friends'] ?? <String>[],
              'friendRequests': targetData['friendRequests'] ?? <String>[],
            },
            SetOptions(merge: true),
          );
        }

        transaction.set(
          targetDoc,
          {
            'friendRequests': FieldValue.arrayUnion([currentUser.uid]),
          },
          SetOptions(merge: true),
        );
      });

      return right(unit);
    } on FirebaseException catch (e) {
      debugPrint('Firebase error sending friend request: ${e.code} ${e.message}');
      if (e.code == 'permission-denied') {
        return left(AuthFailureEnum.permissionDenied);
      }
      return left(AuthFailureEnum.serverError);
    } catch (e) {
      debugPrint('Error sending friend request: $e');
      return left(AuthFailureEnum.serverError);
    }
  }

  @override
  Future<Either<AuthFailureEnum, Unit>> acceptFriendRequest(
      String requesterId,
      ) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return left(AuthFailureEnum.serverError);

    try {
      final batch = _firestore.batch();

      final myDoc = _firestore.collection('users').doc(user.uid);
      final requesterDoc = _firestore.collection('users').doc(requesterId);

      batch.set(
        myDoc,
        {
          'friends': FieldValue.arrayUnion([requesterId]),
          'friendRequests': FieldValue.arrayRemove([requesterId]),
        },
        SetOptions(merge: true),
      );

      batch.set(
        requesterDoc,
        {
          'friends': FieldValue.arrayUnion([user.uid]),
        },
        SetOptions(merge: true),
      );

      await batch.commit();
      return right(unit);
    } catch (e) {
      debugPrint('Error accepting friend request: $e');
      return left(AuthFailureEnum.serverError);
    }
  }

  @override
  Future<Either<AuthFailureEnum, Unit>> declineFriendRequest(
      String requesterId,
      ) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return left(AuthFailureEnum.serverError);

    try {
      await _firestore.collection('users').doc(user.uid).set(
        {
          'friendRequests': FieldValue.arrayRemove([requesterId]),
        },
        SetOptions(merge: true),
      );

      return right(unit);
    } catch (e) {
      debugPrint('Error declining friend request: $e');
      return left(AuthFailureEnum.serverError);
    }
  }

  @override
  Future<Either<AuthFailureEnum, Unit>> removeFriend(String friendId) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return left(AuthFailureEnum.serverError);

    try {
      final batch = _firestore.batch();

      final myDoc = _firestore.collection('users').doc(user.uid);
      final friendDoc = _firestore.collection('users').doc(friendId);

      batch.set(
        myDoc,
        {
          'friends': FieldValue.arrayRemove([friendId]),
        },
        SetOptions(merge: true),
      );

      batch.set(
        friendDoc,
        {
          'friends': FieldValue.arrayRemove([user.uid]),
        },
        SetOptions(merge: true),
      );

      await batch.commit();
      return right(unit);
    } catch (e) {
      debugPrint('Error removing friend: $e');
      return left(AuthFailureEnum.serverError);
    }
  }

  @override
  Future<Either<AuthFailureEnum, List<AuthUserModel>>> getUsersByIds(
      List<String> userIds,
      ) async {
    try {
      if (userIds.isEmpty) return right([]);

      final querySnapshot = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: userIds)
          .get();

      final users = querySnapshot.docs.map((doc) {
        final data = doc.data();

        return AuthUserModel(
          id: doc.id,
          phoneNumber: data['phoneNumber'] as String? ?? '',
          isOnboardingCompleted: data['isOnboardingCompleted'] as bool? ?? false,
          userName: data['userName'] as String?,
          photoUrl: data['photoUrl'] as String?,
          friends: (data['friends'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
              const [],
          friendRequests: (data['friendRequests'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
              const [],
        );
      }).toList();

      return right(users);
    } catch (e) {
      debugPrint('Error getting users by IDs: $e');
      return left(AuthFailureEnum.serverError);
    }
  }
}
