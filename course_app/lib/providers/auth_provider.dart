import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';
import '../services/api_service.dart';

Future<void> _linkInstructorChatAccount(User user) async {
  if (!user.emailVerified) return;

  try {
    final token = await user.getIdToken();
    if (token == null) return;
    await ApiService()
        .postObject('/instructors/chat-account', {}, bearerToken: token)
        .timeout(const Duration(seconds: 7));
  } catch (_) {
    // The app can still sign in and use existing chats while the API is offline.
  }
}

bool _isSafeAuthPhotoUrl(String? value) {
  if (value == null || value.isEmpty) return false;
  final uri = Uri.tryParse(value);
  return uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      value.length <= 2048;
}

Future<void> _updateAuthPhotoUrl(User user, String? photoUrl) async {
  if (!_isSafeAuthPhotoUrl(photoUrl) || user.photoURL == photoUrl) return;
  try {
    await user.updatePhotoURL(photoUrl);
  } on FirebaseAuthException catch (_) {
    // data: URLs and oversized images are kept in Firestore/local prefs only.
  } catch (_) {
    // Authentication profile may be unavailable; app profile remains usable.
  }
}

final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

final appUserProfileProvider = StreamProvider<AppUser?>((ref) {
  return FirebaseAuth.instance
      .authStateChanges()
      .asyncMap((firebaseUser) async {
    if (firebaseUser == null) {
      ref.read(authProvider.notifier).state = null;
      return null;
    }

    final docRef =
        FirebaseFirestore.instance.collection('users').doc(firebaseUser.uid);
    final fallbackName = firebaseUser.displayName?.trim().isNotEmpty == true
        ? firebaseUser.displayName!.trim()
        : firebaseUser.email?.split('@').first ?? 'Learner';

    final prefs = await SharedPreferences.getInstance();
    final localAvatar = prefs.getString('avatar_${firebaseUser.uid}');

    String name = fallbackName;
    String? avatarUrl = localAvatar ?? firebaseUser.photoURL;
    UserRole role = UserRole.student;

    try {
      final snapshot = await docRef
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 5));

      if (snapshot.exists) {
        final data = snapshot.data();
        final storedName = data?['name'] as String?;
        if (storedName?.trim().isNotEmpty == true) {
          name = storedName!.trim();
        }

        final storedAvatar = data?['avatarUrl'] as String?;
        if (storedAvatar?.trim().isNotEmpty == true) {
          avatarUrl = storedAvatar!.trim();
          await prefs.setString('avatar_${firebaseUser.uid}', avatarUrl);
        }

        final rawRole = data?['role'] as String?;
        role = UserRole.values.firstWhere(
          (value) => value.name == rawRole,
          orElse: () => UserRole.student,
        );

        if (avatarUrl != null && avatarUrl.isNotEmpty) {
          await _updateAuthPhotoUrl(firebaseUser, avatarUrl);
          await firebaseUser.reload();
        }
      }
    } catch (_) {
      // Local cache and Firebase Auth remain valid fallbacks.
    }

    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      await prefs.setString('avatar_${firebaseUser.uid}', avatarUrl);
    }

    try {
      await docRef.set({
        'uid': firebaseUser.uid,
        'name': name,
        'email': firebaseUser.email ?? '',
        'role': role.name,
        if (avatarUrl != null && avatarUrl.isNotEmpty) 'avatarUrl': avatarUrl,
        'provider': firebaseUser.providerData.map((p) => p.providerId).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 5));
    } catch (_) {
      // Continue with local/auth profile values.
    }

    final appUser = AppUser(
      uid: firebaseUser.uid,
      name: name,
      email: firebaseUser.email ?? '',
      role: role,
      avatarUrl: avatarUrl,
    );
    ref.read(authProvider.notifier).state = appUser;
    unawaited(_linkInstructorChatAccount(firebaseUser));
    return appUser;
  });
});

final authProvider = StateProvider<AppUser?>((ref) => null);

final authActionsProvider = Provider<AuthActions>((ref) => AuthActions(ref));

class AuthActions {
  AuthActions(this.ref);

  final Ref ref;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<AppUser> _loadUser(
    User firebaseUser, {
    String? displayName,
  }) async {
    final docRef = _firestore.collection('users').doc(firebaseUser.uid);
    final prefs = await SharedPreferences.getInstance();

    final fallbackName = displayName?.trim().isNotEmpty == true
        ? displayName!.trim()
        : firebaseUser.displayName?.trim().isNotEmpty == true
            ? firebaseUser.displayName!.trim()
            : firebaseUser.email?.split('@').first ?? 'Learner';

    String name = fallbackName;
    String? avatarUrl =
        prefs.getString('avatar_${firebaseUser.uid}') ?? firebaseUser.photoURL;
    UserRole role = UserRole.student;

    try {
      final snapshot = await docRef
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 5));

      if (snapshot.exists) {
        final data = snapshot.data();

        final storedName = data?['name'] as String?;
        if (storedName?.trim().isNotEmpty == true) {
          name = storedName!.trim();
        }

        final storedAvatar = data?['avatarUrl'] as String?;
        if (storedAvatar?.trim().isNotEmpty == true) {
          avatarUrl = storedAvatar!.trim();
        }

        final rawRole = data?['role'] as String?;
        role = UserRole.values.firstWhere(
          (value) => value.name == rawRole,
          orElse: () => UserRole.student,
        );
      }
    } catch (_) {
      // Keep local and Firebase Auth values as fallbacks.
    }

    if (avatarUrl?.isNotEmpty == true) {
      await prefs.setString('avatar_${firebaseUser.uid}', avatarUrl!);
      await _updateAuthPhotoUrl(firebaseUser, avatarUrl);
      await firebaseUser.reload();
    }

    try {
      await docRef.set({
        'uid': firebaseUser.uid,
        'name': name,
        'email': firebaseUser.email ?? '',
        'role': role.name,
        if (avatarUrl?.isNotEmpty == true) 'avatarUrl': avatarUrl,
        'provider': firebaseUser.providerData.map((p) => p.providerId).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 5));
    } catch (_) {
      // Authentication still works if Firestore is temporarily unavailable.
    }

    final appUser = AppUser(
      uid: firebaseUser.uid,
      name: name,
      email: firebaseUser.email ?? '',
      role: role,
      avatarUrl: avatarUrl,
    );
    ref.read(authProvider.notifier).state = appUser;
    return appUser;
  }

  Future<AppUser?> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) return null;
    return _loadUser(firebaseUser);
  }

  Future<AppUser> signUp(String name, String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw FirebaseAuthException(
        code: 'no-user',
        message: 'Không thể tạo tài khoản',
      );
    }

    await firebaseUser.updateDisplayName(name.trim());
    await firebaseUser.reload();
    return _loadUser(_auth.currentUser!, displayName: name);
  }

  static bool _googleSignInInitialized = false;

  Future<AppUser> signInWithGoogle() async {
    UserCredential firebaseCredential;

    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      provider.setCustomParameters({'prompt': 'select_account'});
      firebaseCredential = await _auth.signInWithPopup(provider);
    } else {
      final googleSignIn = GoogleSignIn.instance;
      if (!_googleSignInInitialized) {
        await googleSignIn.initialize();
        _googleSignInInitialized = true;
      }
      final account = await googleSignIn.authenticate();
      final authentication = account.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: authentication.idToken,
      );
      firebaseCredential = await _auth.signInWithCredential(credential);
    }
    final firebaseUser = firebaseCredential.user;
    if (firebaseUser == null) {
      throw FirebaseAuthException(
        code: 'no-user',
        message: 'Không thể đăng nhập Google',
      );
    }
    return _loadUser(firebaseUser);
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<bool> verifyEmailForChat() async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw StateError('No email account is signed in.');
    }
    await user.reload();
    final refreshedUser = _auth.currentUser;
    if (refreshedUser == null || refreshedUser.uid != user.uid) {
      throw StateError('Please sign in again.');
    }
    if (refreshedUser.emailVerified) {
      await _linkInstructorChatAccount(refreshedUser);
      return true;
    }
    await refreshedUser.sendEmailVerification();
    return false;
  }

  Future<void> updateName(String name) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Name cannot be empty');
    }

    final current = ref.read(authProvider);
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null || current == null) return;

    await firebaseUser.updateDisplayName(trimmedName);
    await firebaseUser.reload();

    await _firestore.collection('users').doc(current.uid).set({
      'uid': current.uid,
      'name': trimmedName,
      'email': current.email,
      'role': current.role.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    ref.read(authProvider.notifier).state = current.copyWith(name: trimmedName);
  }

  Future<void> updateAvatarBytes(Uint8List bytes, String mimeType) async {
    final current = ref.read(authProvider);
    final firebaseUser = _auth.currentUser;
    if (current == null || firebaseUser == null) {
      throw StateError('Vui lòng đăng nhập lại');
    }

    String persistedAvatar;

    try {
      final extension = mimeType.contains('png')
          ? 'png'
          : mimeType.contains('webp')
              ? 'webp'
              : 'jpg';
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('avatars')
          .child(firebaseUser.uid)
          .child('avatar_${DateTime.now().millisecondsSinceEpoch}.$extension');

      await storageRef.putData(
        bytes,
        SettableMetadata(
          contentType: mimeType,
          cacheControl: 'public,max-age=86400',
        ),
      );
      persistedAvatar = await storageRef.getDownloadURL();
    } catch (_) {
      persistedAvatar = 'data:$mimeType;base64,${base64Encode(bytes)}';
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('avatar_${current.uid}', persistedAvatar);

    try {
      await firebaseUser.updatePhotoURL(persistedAvatar);
      await firebaseUser.reload();
    } catch (_) {
      // The persisted local and Firestore values are still authoritative.
    }

    try {
      await _firestore.collection('users').doc(current.uid).set({
        'avatarUrl': persistedAvatar,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // SharedPreferences and in-app provider preserve the avatar locally.
    }

    ref.read(authProvider.notifier).state =
        current.copyWith(avatarUrl: persistedAvatar);
  }

  Future<void> updateAvatar(String avatarUrl) async {
    final current = ref.read(authProvider);
    final firebaseUser = _auth.currentUser;
    if (current == null || firebaseUser == null) return;

    await firebaseUser.updatePhotoURL(avatarUrl);
    await firebaseUser.reload();

    await _firestore.collection('users').doc(current.uid).set({
      'avatarUrl': avatarUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('avatar_${current.uid}', avatarUrl);

    ref.read(authProvider.notifier).state =
        current.copyWith(avatarUrl: avatarUrl);
  }

  Future<void> signOut() async {
    await _auth.signOut();
    ref.read(authProvider.notifier).state = null;
  }

  Future<void> ensureCurrentUserProfile() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) {
      throw FirebaseAuthException(
        code: 'no-user',
        message: 'Bạn chưa đăng nhập',
      );
    }
    await _loadUser(firebaseUser);
  }
}
