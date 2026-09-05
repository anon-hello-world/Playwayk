import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/auth_user.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  if (Firebase.apps.isEmpty) return const UnavailableAuthService();
  return FirebaseAuthService(
    firebaseAuth: FirebaseAuth.instance,
    googleSignIn: GoogleSignIn.instance,
  );
});

final authStateProvider = StreamProvider<AuthUser?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges();
});

abstract interface class AuthService {
  AuthUser? get currentUser;

  Stream<AuthUser?> authStateChanges();

  Future<AuthUser> signInWithGoogle();

  Future<AuthUser> signInWithApple();

  Future<void> signOut();

  Future<void> deleteAccount();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({
    required FirebaseAuth firebaseAuth,
    required GoogleSignIn googleSignIn,
  }) : _firebaseAuth = firebaseAuth,
       _googleSignIn = googleSignIn;

  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  Future<void>? _googleInitialization;

  @override
  AuthUser? get currentUser => _mapUser(_firebaseAuth.currentUser);

  @override
  Stream<AuthUser?> authStateChanges() {
    return _firebaseAuth.authStateChanges().map(_mapUser);
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    try {
      final credential = await _googleCredential();
      final result = await _firebaseAuth.signInWithCredential(credential);
      return _requireUser(result.user);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        throw const AuthCancelledException();
      }
      throw AuthException(_googleErrorMessage(error));
    } on FirebaseAuthException catch (error) {
      throw AuthException(_firebaseErrorMessage(error));
    }
  }

  @override
  Future<AuthUser> signInWithApple() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      throw const AuthException('Apple Sign-In is only available on iOS.');
    }
    try {
      final result = await _firebaseAuth.signInWithProvider(
        AppleAuthProvider()
          ..addScope('email')
          ..addScope('name'),
      );
      return _requireUser(result.user);
    } on FirebaseAuthException catch (error) {
      if (_isCancellation(error.code)) throw const AuthCancelledException();
      throw AuthException(_firebaseErrorMessage(error));
    }
  }

  @override
  Future<void> signOut() async {
    final hasGoogleProvider = _firebaseAuth.currentUser?.providerData.any(
      (profile) => profile.providerId == GoogleAuthProvider.PROVIDER_ID,
    );
    await _firebaseAuth.signOut();
    if (hasGoogleProvider != true) return;
    try {
      await _ensureGoogleInitialized();
      await _googleSignIn.signOut();
    } on Object {
      // Firebase is already signed out. A stale provider session must not keep
      // the user inside the app.
    }
  }

  @override
  Future<void> deleteAccount() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) throw const AuthException('No account is signed in.');

    try {
      if (user.providerData.any(
        (profile) => profile.providerId == GoogleAuthProvider.PROVIDER_ID,
      )) {
        final credential = await _googleCredential();
        await user.reauthenticateWithCredential(credential);
        await user.delete();
        try {
          await _googleSignIn.disconnect();
        } on Object {
          // The Firebase account is already deleted. Provider cleanup must not
          // leave the UI reporting that deletion failed.
        }
        return;
      }

      if (user.providerData.any(
        (profile) => profile.providerId == AppleAuthProvider.PROVIDER_ID,
      )) {
        final result = await user.reauthenticateWithProvider(
          AppleAuthProvider()
            ..addScope('email')
            ..addScope('name'),
        );
        final authorizationCode = result.additionalUserInfo?.authorizationCode;
        if (authorizationCode != null && authorizationCode.isNotEmpty) {
          await _firebaseAuth.revokeTokenWithAuthorizationCode(
            authorizationCode,
          );
        }
        await user.delete();
        return;
      }

      await user.delete();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        throw const AuthCancelledException();
      }
      throw AuthException(_googleErrorMessage(error));
    } on FirebaseAuthException catch (error) {
      if (_isCancellation(error.code)) throw const AuthCancelledException();
      throw AuthException(_firebaseErrorMessage(error));
    }
  }

  Future<OAuthCredential> _googleCredential() async {
    await _ensureGoogleInitialized();
    final account = await _googleSignIn.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const AuthException(
        'Google did not return a valid identity token. Please try again.',
      );
    }
    return GoogleAuthProvider.credential(idToken: idToken);
  }

  Future<void> _ensureGoogleInitialized() {
    return _googleInitialization ??= _googleSignIn.initialize();
  }

  AuthUser _requireUser(User? user) {
    final mapped = _mapUser(user);
    if (mapped == null) {
      throw const AuthException('Sign-in completed without a user account.');
    }
    return mapped;
  }

  static AuthUser? _mapUser(User? user) {
    if (user == null) return null;
    return AuthUser(
      id: user.uid,
      displayName: user.displayName,
      email: user.email,
      photoUrl: user.photoURL,
      providerIds: user.providerData
          .map((profile) => profile.providerId)
          .toSet(),
    );
  }

  static bool _isCancellation(String code) => const <String>{
    'canceled',
    'cancelled',
    'web-context-canceled',
    'web-context-cancelled',
  }.contains(code);

  static String _googleErrorMessage(GoogleSignInException error) {
    return switch (error.code) {
      GoogleSignInExceptionCode.clientConfigurationError =>
        'Google Sign-In is not configured for this build. Check its signing certificate.',
      GoogleSignInExceptionCode.providerConfigurationError =>
        'Google Sign-In is unavailable. Please check the Firebase provider setup.',
      GoogleSignInExceptionCode.uiUnavailable =>
        'Google Sign-In could not open. Please try again.',
      _ => error.description ?? 'Google Sign-In failed. Please try again.',
    };
  }

  static String _firebaseErrorMessage(FirebaseAuthException error) {
    return switch (error.code) {
      'account-exists-with-different-credential' =>
        'An account already exists with this email using another sign-in method.',
      'credential-already-in-use' =>
        'This sign-in is already connected to another account.',
      'invalid-credential' => 'The sign-in credential is no longer valid.',
      'network-request-failed' =>
        'Could not reach Firebase. Check your connection and try again.',
      'operation-not-allowed' =>
        'This sign-in method is not enabled in Firebase.',
      'requires-recent-login' =>
        'Please sign in again before deleting your account.',
      'too-many-requests' => 'Too many attempts. Please wait and try again.',
      'user-disabled' => 'This account has been disabled.',
      _ => error.message ?? 'Authentication failed. Please try again.',
    };
  }
}

class UnavailableAuthService implements AuthService {
  const UnavailableAuthService();

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> authStateChanges() => Stream<AuthUser?>.value(null);

  @override
  Future<void> deleteAccount() => _unavailable();

  @override
  Future<AuthUser> signInWithApple() => _unavailable();

  @override
  Future<AuthUser> signInWithGoogle() => _unavailable();

  @override
  Future<void> signOut() => _unavailable();

  Future<T> _unavailable<T>() {
    throw const AuthException('Firebase Authentication is not initialized.');
  }
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;
}

class AuthCancelledException extends AuthException {
  const AuthCancelledException() : super('Authentication was cancelled.');
}
