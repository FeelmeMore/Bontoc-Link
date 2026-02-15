import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'AppUser.dart';
import 'data_store.dart';

class Session {
  static AppUser? currentUser;

  static const _CURR_KEY = 'bontoc_current_user_email_v1';

  static FirebaseAuth auth = FirebaseAuth.instance;

  /// Restore the last logged-in user from SharedPreferences and Firestore
  static Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_CURR_KEY);

    if (email != null) {
      try {
        // Try to find user in DataRepository first (if loaded)
        final matchingUsers = DataRepository.users.where((u) => u.email == email);
        if (matchingUsers.isNotEmpty) {
          currentUser = matchingUsers.first;
          return;
        }

        // If not found in DataRepository, fetch from Firestore
        final userDoc = await FirebaseFirestore.instance
            .collection('Users')
            .where('Email', isEqualTo: email)
            .get();

        if (userDoc.docs.isNotEmpty) {
          final userData = userDoc.docs.first.data();
          final firebaseUser = FirebaseAuth.instance.currentUser;

          if (firebaseUser != null) {
            currentUser = AppUser(
              id: firebaseUser.uid,
              email: userData['Email'] ?? '',
              role: userData['Role'] ?? 'client',
              displayName:
                  "${userData['FirstName'] ?? ''} ${userData['MiddleInitial']?.isNotEmpty == true ? '${userData['MiddleInitial']}. ' : ''}${userData['LastName'] ?? ''}${userData['NameExtension']?.isNotEmpty == true ? ', ${userData['NameExtension']}' : ''}",
              mobile: userData['Mobile'] ?? '',
              address: userData['Address'] ?? '',
              age: userData['Age'] ?? '',
              gender: userData['Gender'] ?? '',
            );
          }
        } else {
          currentUser = null;
        }
      } catch (e) {
        print('Error restoring session: $e');
        currentUser = null;
      }
    } else {
      currentUser = null;
    }
  }

  /// Set the current user and save to SharedPreferences
  static Future<void> setUser(AppUser user) async {
    currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_CURR_KEY, user.email);
  }

  /// Clear the current user from memory and SharedPreferences
  static Future<void> clear() async {
    currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    auth.signOut();
    await prefs.remove(_CURR_KEY);
  }

  /// ✅ Added helper method so profile pages can just call Session.getUser()
  static Future<AppUser?> getUser() async {
    if (currentUser == null) {
      await restore();
    }
    return currentUser;
  }
}

