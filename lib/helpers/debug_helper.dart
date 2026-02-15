import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:html' as html; // Web-specific import

class DebugHelper {
  static const String _projectId = 'bontocdb'; // Actual Firebase project ID

  // Firebase Console URLs
  static const String _firestoreBaseUrl =
      'https://console.firebase.google.com/project/$_projectId/firestore';
  static const String _indexesUrl =
      'https://console.firebase.google.com/project/$_projectId/firestore/indexes';
  static const String _rulesUrl =
      'https://console.firebase.google.com/project/$_projectId/firestore/rules';
  static const String _usageUrl =
      'https://console.firebase.google.com/project/$_projectId/firestore/usage';

  /// Log a debug message with Firebase console link
  static void logWithFirebaseLink({
    required String message,
    String? collection,
    String? documentId,
    FirebaseDebugType type = FirebaseDebugType.general,
  }) {
    if (!kDebugMode) return;

    final String url = _buildFirebaseUrl(type, collection, documentId);
    final String clickableMessage = _buildClickableMessage(message, url);

    print('🔧 DEBUG: $clickableMessage');

    // Also log the raw URL for easy copying
    print('🔗 Firebase Console: $url');
    print('─' * 50);
  }

  /// Log chat-specific debug information
  static void logChatDebug({
    required String action,
    String? conversationId,
    String? messageId,
    String? error,
    Map<String, dynamic>? data,
  }) {
    if (!kDebugMode) return;

    print('💬 CHAT DEBUG: $action');

    if (conversationId != null) {
      final conversationUrl =
          '$_firestoreBaseUrl/data/Conversations/$conversationId';
      print('🔗 Conversation: $conversationUrl');
    }

    if (messageId != null && conversationId != null) {
      final messageUrl = '$_firestoreBaseUrl/data/Messages/$messageId';
      print('🔗 Message: $messageUrl');
    }

    if (error != null) {
      print('❌ Error: $error');
      // Direct link to indexes if it's likely an index issue
      if (error.toLowerCase().contains('index') ||
          error.toLowerCase().contains('query')) {
        print('🔗 Check Indexes: $_indexesUrl');
      }
    }

    if (data != null) {
      print('📊 Data: $data');
    }

    print('─' * 50);
  }

  /// Log bookmark-specific debug information
  static void logBookmarkDebug({
    required String action,
    String? userId,
    String? propertyId,
    String? bookmarkId,
    String? error,
  }) {
    if (!kDebugMode) return;

    print('🔖 BOOKMARK DEBUG: $action');

    if (bookmarkId != null) {
      final bookmarkUrl = '$_firestoreBaseUrl/data/Bookmarks/$bookmarkId';
      print('🔗 Bookmark: $bookmarkUrl');
    }

    if (userId != null) {
      final userBookmarksUrl =
          '$_firestoreBaseUrl/data/Bookmarks?userId=$userId';
      print('🔗 User Bookmarks: $userBookmarksUrl');
    }

    if (error != null) {
      print('❌ Error: $error');
      if (error.toLowerCase().contains('index') ||
          error.toLowerCase().contains('query')) {
        print('🔗 Check Indexes: $_indexesUrl');
      }
    }

    print('─' * 50);
  }

  /// Log Firestore query debug information
  static void logQueryDebug({
    required String collection,
    required String query,
    String? error,
    int? resultCount,
    Duration? duration,
  }) {
    if (!kDebugMode) return;

    print('🔍 QUERY DEBUG: $collection');
    print('📝 Query: $query');

    if (resultCount != null) {
      print('📊 Results: $resultCount items');
    }

    if (duration != null) {
      print('⏱️ Duration: ${duration.inMilliseconds}ms');
    }

    if (error != null) {
      print('❌ Query Error: $error');

      // Provide specific guidance based on error type
      if (error.toLowerCase().contains('index')) {
        print('🔗 Create Index: $_indexesUrl');
        print(
            '💡 Tip: Click the link in the error message to auto-create the index');
      } else if (error.toLowerCase().contains('permission')) {
        print('🔗 Check Rules: $_rulesUrl');
      }
    }

    final collectionUrl = '$_firestoreBaseUrl/data/$collection';
    print('🔗 Collection: $collectionUrl');
    print('─' * 50);
  }

  /// Copy Firebase URL to clipboard
  static Future<void> copyFirebaseUrlToClipboard(FirebaseDebugType type,
      [String? collection, String? documentId]) async {
    final url = _buildFirebaseUrl(type, collection, documentId);
    await Clipboard.setData(ClipboardData(text: url));
    print('📋 Copied to clipboard: $url');
  }

  /// Open Firebase console in browser (Web-optimized)
  static Future<void> openFirebaseConsole(FirebaseDebugType type,
      [String? collection, String? documentId]) async {
    final url = _buildFirebaseUrl(type, collection, documentId);

    try {
      // Web-optimized URL opening
      if (kIsWeb) {
        // Use dart:html for web
        try {
          html.window.open(url, '_blank');
          print('🌐 Opened Firebase Console in new tab: $url');
          return;
        } catch (e) {
          print('⚠️ Web window.open failed, trying url_launcher: $e');
        }
      }

      // Fallback to url_launcher
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        print('🌐 Opened: $url');
      } else {
        print('❌ Cannot launch URL: $url');
        // Fallback: copy to clipboard
        await copyFirebaseUrlToClipboard(type, collection, documentId);
      }
    } catch (e) {
      print('❌ Error opening URL: $e');
      await copyFirebaseUrlToClipboard(type, collection, documentId);
    }
  }

  /// Build Firebase console URL based on type
  static String _buildFirebaseUrl(FirebaseDebugType type,
      [String? collection, String? documentId]) {
    switch (type) {
      case FirebaseDebugType.indexes:
        return _indexesUrl;
      case FirebaseDebugType.rules:
        return _rulesUrl;
      case FirebaseDebugType.usage:
        return _usageUrl;
      case FirebaseDebugType.collection:
        return collection != null
            ? '$_firestoreBaseUrl/data/$collection'
            : _firestoreBaseUrl;
      case FirebaseDebugType.document:
        return collection != null && documentId != null
            ? '$_firestoreBaseUrl/data/$collection/$documentId'
            : _firestoreBaseUrl;
      case FirebaseDebugType.general:
      default:
        return _firestoreBaseUrl;
    }
  }

  /// Build clickable message with URL
  static String _buildClickableMessage(String message, String url) {
    return '$message\n🔗 Click to open: $url';
  }

  /// Get project configuration info
  static void logProjectInfo() {
    if (!kDebugMode) return;

    print('🏗️ FIREBASE PROJECT INFO');
    print('📋 Project ID: $_projectId');
    print('🔗 Firestore Console: $_firestoreBaseUrl');
    print('🔗 Indexes: $_indexesUrl');
    print('🔗 Rules: $_rulesUrl');
    print('🔗 Usage: $_usageUrl');
    print('─' * 50);
  }

  /// Log common debugging commands
  static void logDebuggingTips() {
    if (!kDebugMode) return;

    print('💡 DEBUGGING TIPS');
    print('1. Check browser console for Firestore errors');
    print('2. Missing index errors will show auto-creation links');
    print('3. Use Firebase Emulator for local testing');
    print('4. Monitor Firestore usage in console');
    print('🔗 Firebase Console: $_firestoreBaseUrl');
    print('─' * 50);
  }
}

enum FirebaseDebugType {
  general,
  indexes,
  rules,
  usage,
  collection,
  document,
}
