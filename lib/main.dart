// lib/main.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
// 1. IMPORT kIsWeb to detect if we are on a browser
import 'package:flutter/foundation.dart' show kIsWeb; 

import 'data/data_store.dart';
import 'data/session.dart';
import 'welcome_page.dart';
import 'login.dart';
import 'signup.dart';
import 'client_pages/client_home.dart';
import 'landlord_pages/landlord_home.dart';
import 'admin_pages/admin_home.dart';
import 'admin_pages/admin_properties.dart';
import 'firebase_options.dart';


// ------------------------------------------------------------------
// FCM TOP-LEVEL HANDLER
// ------------------------------------------------------------------
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  print("Handling a background message: ${message.messageId}");
}

// ------------------------------------------------------------------
// FCM TOKEN MANAGEMENT
// ------------------------------------------------------------------
Future<void> saveUserFCMToken(String userId) async {
  try {
    String? fcmToken = await FirebaseMessaging.instance.getToken();
    if (fcmToken != null) {
      await FirebaseFirestore.instance.collection('Users').doc(userId).set(
        {
          'fcm_token': fcmToken,
          'last_active': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      print('✅ FCM Token saved for user: $userId');
    }
  } catch (e) {
    print('🚨 Error saving FCM Token: $e');
  }
}

// ------------------------------------------------------------------
// MAIN FUNCTION
// ------------------------------------------------------------------
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print("🔥 Firebase initialized successfully!");
  } catch (e) {
    print("❌ Firebase failed to initialize: $e");
    Fluttertoast.showToast(msg: "Firebase initialization failed");
    return;
  }

  // Only set local persistence on mobile (Web handles it automatically)
  if (!kIsWeb) {
    await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
  }

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    print('Got a foreground message: ${message.notification?.title}');
  });

  await DataRepository.init();
  await Session.restore();

  try {
    await registerAdmin();
  } catch (e) {
    print("Admin registration process error (non-fatal): $e");
  }

  if (Session.currentUser != null) {
    await saveUserFCMToken(Session.currentUser!.id); 
  }

  runApp(const BontocLinkApp());
}

// ------------------------------------------------------------------
// REGISTER ADMIN (Unchanged)
// ------------------------------------------------------------------
Future<void> registerAdmin() async {
  final firestore = FirebaseFirestore.instance;
  const String adminEmail = 'Admin1@admin.com';
  const String adminPassword = 'Admin123';

  try {
    await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: adminEmail,
      password: adminPassword,
    );
  } on FirebaseAuthException catch (e) {
    if (e.code != 'email-already-in-use') {
      rethrow;
    }
  }

  final adminDoc =
      await firestore.collection('Users').where('Email', isEqualTo: adminEmail).limit(1).get();

  if (adminDoc.docs.isEmpty) {
    await firestore.collection('Users').add({
      'Email': adminEmail,
      'FirstName': 'Admin',
      'MiddleInitial': '',
      'LastName': 'User',
      'NameExtension': '',
      'Mobile': '0000000000',
      'Address': 'Admin Address',
      'Age': '30',
      'Role': 'admin',
    });
  }
}

// ------------------------------------------------------------------
// BONTOC LINK APP WIDGET (FIXED & RESPONSIVE)
// ------------------------------------------------------------------
class BontocLinkApp extends StatelessWidget {
  const BontocLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 1. USE LAYOUT BUILDER to decide which design size to use
    return LayoutBuilder(
      builder: (context, constraints) {
        
        // If width > 600, we treat it as a Tablet/Desktop
        final bool isLargeScreen = kIsWeb || constraints.maxWidth > 600;
        
        // Define Design Size:
        // Mobile: 360 x 690 (Standard Android)
        // Web/Tablet: 1024 x 768 (Standard Desktop)
        final Size designSize = isLargeScreen 
            ? const Size(1024, 768) 
            : const Size(360, 690);

        return ScreenUtilInit(
          designSize: designSize,
          minTextAdapt: true, 
          splitScreenMode: true,
          
          // 2. INITIALIZE MATERIAL APP
          builder: (context, child) {
            return MaterialApp(
              title: 'Bontoc Link: Boarding House, Apartment, and Venue Finder',
              debugShowCheckedModeBanner: false,
              
              // 3. SAFE THEME CONFIGURATION
              theme: ThemeData(
                primarySwatch: Colors.blue,
                useMaterial3: true,
                appBarTheme: const AppBarTheme(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                // CRITICAL FIX: Removed the global textTheme.apply() that caused the crash.
                // You can now manually use .sp on Text widgets where needed.
              ),
              
              // 4. GLOBAL BUILDER FOR TEXT SCALING
              // This ensures the app respects ScreenUtil but ignores system "Large Text" settings
              // that might break your layout.
              builder: (context, widget) {
                // Initialize ScreenUtil for the context
                ScreenUtil.init(context); 
                return MediaQuery(
                  // Force text scale factor to 1.0 to prevent layout breakage
                  data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.0)),
                  child: widget!,
                );
              },

              initialRoute: '/',
              routes: {
                '/': (context) => const WelcomePage(),
                '/login': (context) => const LoginPage(),
                '/signup': (context) => const SignUpPage(),
                '/client_home': (context) => const ClientHome(),
                '/landlord_home': (context) => const LandlordHome(),
                '/admin_home': (context) => const AdminHome(),
                '/admin_properties': (context) => const AdminPropertiesPage(),
              },
            );
          },
        );
      },
    );
  }
}