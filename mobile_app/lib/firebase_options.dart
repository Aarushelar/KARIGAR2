import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Generated template and configuration for KARIGAR Civil Construction Site Manager.
/// Note: To connect to your own Firebase project, replace the credentials below
/// or download your `google-services.json` from Firebase Console.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA_placeholder_for_karigar_project_key',
    appId: '1:103948572910:android:a1b2c3d4e5f6g7h8i9j0k1',
    messagingSenderId: '103948572910',
    projectId: 'karigar-site-manager',
    storageBucket: 'karigar-site-manager.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyA_placeholder_for_karigar_project_key',
    appId: '1:103948572910:ios:a1b2c3d4e5f6g7h8i9j0k1',
    messagingSenderId: '103948572910',
    projectId: 'karigar-site-manager',
    storageBucket: 'karigar-site-manager.appspot.com',
    iosBundleId: 'com.sitemanager.app.mobileApp',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA_placeholder_for_karigar_project_key',
    appId: '1:103948572910:web:a1b2c3d4e5f6g7h8i9j0k1',
    messagingSenderId: '103948572910',
    projectId: 'karigar-site-manager',
    storageBucket: 'karigar-site-manager.appspot.com',
  );
}
