// Firebase configuration for Android and Web.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'Firebase is not configured for ${defaultTargetPlatform.name}.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAjGwWRedhfiIseTM1YTvbXxbChFmeSXO4',
    appId: '1:963141382594:android:e97265b8d40e9bd837265b',
    messagingSenderId: '963141382594',
    projectId: 'week8-7d202',
    authDomain: 'week8-7d202.firebaseapp.com',
    storageBucket: 'week8-7d202.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAjGwWRedhfiIseTM1YTvbXxbChFmeSXO4',
    appId: '1:963141382594:android:e97265b8d40e9bd837265b',
    messagingSenderId: '963141382594',
    projectId: 'week8-7d202',
    storageBucket: 'week8-7d202.firebasestorage.app',
  );
}
