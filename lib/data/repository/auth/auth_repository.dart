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
      
      // Return a stream that listens to the user's Firestore document
      return _firestore.collection('users').doc(user.uid).snapshots().map((snapshot) {
        if (snapshot.exists) {
          final userData = snapshot.data();
          final bool isOnboardingCompleted = userData?['isOnboardingCompleted'] as bool? ?? false;
          final List<String> friends = (userData?['friends'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const [];
          final List<String> friendRequests = (userData?['friendRequests'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const [];
          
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
        final bool isOnboardingCompleted = userData?['isOnboardingCompleted'] as bool? ?? false;
        final List<String> friends = (userData?['friends'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const [];
        final List<String> friendRequests = (userData?['friendRequests'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const [];
        
        return some(baseUserModel.copyWith(
          isOnboardingCompleted: isOnboardingCompleted,
          friends: friends,
          friendRequests: friendRequests,
        ));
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
      // We don't rethrow, as signOut should be a silent operation that doesn't fail
    }
  }

  String _synthesizeEmail(String username) {
    // Remove extra spaces and make lowercase for consistency
    final cleanUsername = username.trim().toLowerCase();
    return '$cleanUsername@fluttersocialchat.com';
  }

  @override
  Future<Either<AuthFailureEnum, Unit>> signInWithUsernameAndPassword({
    required String username,
    required String password,
  }) async {
    try {
      final email = _synthesizeEmail(username);
      
      final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      final user = userCredential.user;
      if (user != null) {
        final userDoc = _firestore.collection('users').doc(user.uid);
        await userDoc.update({
          'lastLogin': FieldValue.serverTimestamp(),
        });
      }
      return right(unit);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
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
      final email = _synthesizeEmail(username);
      
      // Username uniqueness is enforced by Firebase Auth via the synthesized email.
      // No need to query Firestore before authentication.
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      final user = userCredential.user;
      if (user != null) {
        // Create user document
        final userDoc = _firestore.collection('users').doc(user.uid);
        await userDoc.set({
          'userName': name,                                      // Display name
          'username_lower': username.trim().toLowerCase(),       // Unique username (lowercase)
          'email': email,
          'isOnboardingCompleted': true, // Auto set onboarding to true if we just need chat
          'createdAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
          'friends': [],                                         // Initialized
          'friendRequests': [],                                  // Initialized
        });
        
        await user.updateDisplayName(name); // set the firebase auth profile name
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

    await user.updateDisplayName(displayName);
    await _updateUserDataInFirestore({'userName': displayName});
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
      await user.updateDisplayName(displayName);
      firestoreData['userName'] = displayName;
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
      // Optimized: Use transaction to ensure atomic operations
      await _firestore.runTransaction((transaction) async {
        final docSnapshot = await transaction.get(userDoc);

        if (docSnapshot.exists) {
          transaction.update(userDoc, data);
        } else {
          // Include required fields if creating a new document
          final completeData = {
            'userName': user.displayName ?? 'User',
            'phoneNumber': user.phoneNumber ?? '',
            'isOnboardingCompleted': false,
            'createdAt': FieldValue.serverTimestamp(),
            ...data,
          };
          transaction.set(userDoc, completeData);
        }
      });
    } catch (e) {
      debugPrint('Error updating Firestore data: $e');
    }
  }

  @override
  Future<Either<AuthFailureEnum, List<AuthUserModel>>> searchUsersByUsername(String query) async {
    try {
      final lowercaseQuery = query.trim().toLowerCase();
      if (lowercaseQuery.isEmpty) return right([]);

      final querySnapshot = await _firestore
          .collection('users')
          .where('username_lower', isGreaterThanOrEqualTo: lowercaseQuery)
          .where('username_lower', isLessThanOrEqualTo: '$lowercaseQuery\uf8ff')
          .limit(20)
          .get();

      final users = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return AuthUserModel(
          id: doc.id,
          phoneNumber: data['phoneNumber'] as String? ?? '',
          isOnboardingCompleted: data['isOnboardingCompleted'] as bool? ?? false,
          userName: data['userName'] as String?,
          photoUrl: data['photoUrl'] as String?,
          friends: (data['friends'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const [],
          friendRequests: (data['friendRequests'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const [],
        );
      }).where((user) => user.id != _firebaseAuth.currentUser?.uid).toList();

      return right(users);
    } catch (e) {
      debugPrint('Error searching users: $e');
      return left(AuthFailureEnum.serverError);
    }
  }

  @override
  Future<Either<AuthFailureEnum, Unit>> sendFriendRequest(String targetUserId) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return left(AuthFailureEnum.serverError);

    try {
      final targetUserDoc = _firestore.collection('users').doc(targetUserId);
      await targetUserDoc.set({
        'friendRequests': FieldValue.arrayUnion([user.uid])
      }, SetOptions(merge: true));
      return right(unit);
    } catch (e) {
      debugPrint('Error sending friend request: $e');
      return left(AuthFailureEnum.serverError);
    }
  }

  @override
  Future<Either<AuthFailureEnum, Unit>> acceptFriendRequest(String requesterId) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return left(AuthFailureEnum.serverError);

    try {
      final batch = _firestore.batch();
      
      final myDoc = _firestore.collection('users').doc(user.uid);
      final requesterDoc = _firestore.collection('users').doc(requesterId);

      // Add to my friends, remove from my requests
      batch.update(myDoc, {
        'friends': FieldValue.arrayUnion([requesterId]),
        'friendRequests': FieldValue.arrayRemove([requesterId])
      });

      // Add me to requester's friends
      batch.update(requesterDoc, {
        'friends': FieldValue.arrayUnion([user.uid])
      });

      await batch.commit();
      return right(unit);
    } catch (e) {
      debugPrint('Error accepting friend request: $e');
      return left(AuthFailureEnum.serverError);
    }
  }

  @override
  Future<Either<AuthFailureEnum, Unit>> declineFriendRequest(String requesterId) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return left(AuthFailureEnum.serverError);

    try {
      await _firestore.collection('users').doc(user.uid).update({
        'friendRequests': FieldValue.arrayRemove([requesterId])
      });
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

      batch.update(myDoc, {
        'friends': FieldValue.arrayRemove([friendId])
      });

      batch.update(friendDoc, {
        'friends': FieldValue.arrayRemove([user.uid])
      });

      await batch.commit();
      return right(unit);
    } catch (e) {
      debugPrint('Error removing friend: $e');
      return left(AuthFailureEnum.serverError);
    }
  }

  @override
  Future<Either<AuthFailureEnum, List<AuthUserModel>>> getUsersByIds(List<String> userIds) async {
    try {
      if (userIds.isEmpty) return right([]);

      // Firestore whereIn has a limit of 10-30 items usually, 
      // but for friend requests it should be fine.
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
          friends: (data['friends'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const [],
          friendRequests: (data['friendRequests'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const [],
        );
      }).toList();

      return right(users);
    } catch (e) {
      debugPrint('Error getting users by IDs: $e');
      return left(AuthFailureEnum.serverError);
    }
  }
}
