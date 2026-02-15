import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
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
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBKDF3aCkqbz_jj_tJsCg6ifUdbwBYZfqM',
    appId: '1:656988681929:web:6c05d727e0358f6430bf18',
    messagingSenderId: '656988681929',
    projectId: 'bontocdb',
    authDomain: 'bontocdb.firebaseapp.com',
    storageBucket: 'bontocdb.firebasestorage.app',
    measurementId: 'G-C4583WR3QF',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAtp7v7ELE6KEbPPdS2U9tWonBOD4GzjRI',
    appId: '1:656988681929:android:78fdde6d4af2e78d30bf18',
    messagingSenderId: '656988681929',
    projectId: 'bontocdb',
    storageBucket: 'bontocdb.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyChJV6ER0JnsnaB0GovS6eQpW0DbzlDITE',
    appId: '1:656988681929:ios:9c8503e5526eb66f30bf18',
    messagingSenderId: '656988681929',
    projectId: 'bontocdb',
    storageBucket: 'bontocdb.firebasestorage.app',
    iosBundleId: 'com.example.bontocLink',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyChJV6ER0JnsnaB0GovS6eQpW0DbzlDITE',
    appId: '1:656988681929:ios:9c8503e5526eb66f30bf18',
    messagingSenderId: '656988681929',
    projectId: 'bontocdb',
    storageBucket: 'bontocdb.firebasestorage.app',
    iosBundleId: 'com.example.bontocLink',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBKDF3aCkqbz_jj_tJsCg6ifUdbwBYZfqM',
    appId: '1:656988681929:web:24da2aa3b8fa627d30bf18',
    messagingSenderId: '656988681929',
    projectId: 'bontocdb',
    authDomain: 'bontocdb.firebaseapp.com',
    storageBucket: 'bontocdb.firebasestorage.app',
    measurementId: 'G-F039TC03ZC',
  );
}
