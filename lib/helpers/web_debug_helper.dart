import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
// Web-specific imports for Flutter web deployment
import 'dart:html' as html show window;

/// Web-optimized debug helper for Firebase console access
class WebDebugHelper {
  static const String _projectId = 'bontocdb';

  // Firebase Console URLs
  static const String _firestoreBaseUrl =
      'https://console.firebase.google.com/project/$_projectId/firestore';
  static const String _indexesUrl =
      'https://console.firebase.google.com/project/$_projectId/firestore/indexes';
  static const String _rulesUrl =
      'https://console.firebase.google.com/project/$_projectId/firestore/rules';
  static const String _usageUrl =
      'https://console.firebase.google.com/project/$_projectId/firestore/usage';

  /// Enhanced web logging for Firebase debugging
  static void logWithWebConsole({
    required String message,
    String? collection,
    String? documentId,
    WebDebugType type = WebDebugType.general,
  }) {
    if (!kDebugMode) return;

    final String url = _buildFirebaseUrl(type, collection, documentId);

    // Web-optimized console logging
    if (kIsWeb) {
      print('🔧 WEB DEBUG: $message');
      print('🔗 Firebase URL: $url');
      print('💡 Tip: Copy URL above and open in browser');
    } else {
      print('🔧 DEBUG: $message');
      print('🔗 Firebase Console: $url');
    }

    print('─' * 60);
  }

  /// Web-optimized Firebase console opener
  static Future<void> openFirebaseConsoleWeb(WebDebugType type,
      [String? collection, String? documentId]) async {
    final url = _buildFirebaseUrl(type, collection, documentId);

    if (kIsWeb) {
      try {
        // Web-specific URL opening
        html.window.open(url, '_blank');
        print('🌐 Opened Firebase Console in new tab: $url');
      } catch (e) {
        print('❌ Failed to open Firebase Console: $e');
        await _fallbackCopyToClipboard(url);
      }
    } else {
      // Fallback for non-web platforms
      try {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          await _fallbackCopyToClipboard(url);
        }
      } catch (e) {
        await _fallbackCopyToClipboard(url);
      }
    }
  }

  /// Enhanced chat debug for web
  static void logChatDebugWeb({
    required String action,
    String? conversationId,
    String? messageId,
    String? error,
    Map<String, dynamic>? data,
  }) {
    if (!kDebugMode) return;

    print('💬 WEB CHAT DEBUG: $action');

    if (conversationId != null) {
      final conversationUrl =
          '$_firestoreBaseUrl/data/Conversations/$conversationId';
      print('🔗 Conversation: $conversationUrl');
    }

    if (messageId != null) {
      final messageUrl = '$_firestoreBaseUrl/data/Messages/$messageId';
      print('📨 Message: $messageUrl');
    }

    if (error != null) {
      print('❌ Error: $error');
      if (error.toLowerCase().contains('index')) {
        print('🔗 Fix Indexes: $_indexesUrl');
      }
    }

    if (data != null) {
      print('📊 Data: $data');
    }

    print('─' * 60);
  }

  /// Enhanced query debug for web
  static void logQueryDebugWeb({
    required String collection,
    required String query,
    String? error,
    int? resultCount,
    Duration? duration,
  }) {
    if (!kDebugMode) return;

    print('🔍 WEB QUERY DEBUG: $collection');
    print('📝 Query: $query');

    if (resultCount != null) {
      print('📊 Results: $resultCount items');
    }

    if (duration != null) {
      print('⏱️ Duration: ${duration.inMilliseconds}ms');
    }

    if (error != null) {
      print('❌ Query Error: $error');

      if (error.toLowerCase().contains('index')) {
        print('🔗 Create Index: $_indexesUrl');
        print('💡 Click the Firebase error link to auto-create indexes');
      }
    }

    final collectionUrl = '$_firestoreBaseUrl/data/$collection';
    print('🔗 Collection: $collectionUrl');
    print('─' * 60);
  }

  /// Web deployment info
  static void logWebDeploymentInfo() {
    if (!kDebugMode) return;

    print('🌐 WEB DEPLOYMENT DEBUG INFO');
    print('📋 Project ID: $_projectId');
    print('🔗 Firestore Console: $_firestoreBaseUrl');
    print('🔗 Indexes: $_indexesUrl');
    print('🔗 Rules: $_rulesUrl');
    print('🔗 Usage: $_usageUrl');
    print('💡 Use F12 browser tools for enhanced debugging');
    print('─' * 60);
  }

  /// Create web-optimized debug shortcuts
  static void setupWebDebugShortcuts() {
    if (!kIsWeb || !kDebugMode) return;

    print('🔧 Web debug shortcuts initialized');
    print('💡 Use browser dev tools (F12) for enhanced debugging');
    print('🔗 Firebase Console: $_firestoreBaseUrl');
    print('🔗 Indexes: $_indexesUrl');
  }

  /// Copy to clipboard fallback
  static Future<void> _fallbackCopyToClipboard(String url) async {
    try {
      await Clipboard.setData(ClipboardData(text: url));
      print('📋 URL copied to clipboard: $url');
    } catch (e) {
      print('❌ Failed to copy URL: $url');
    }
  }

  /// Build Firebase URL
  static String _buildFirebaseUrl(WebDebugType type,
      [String? collection, String? documentId]) {
    switch (type) {
      case WebDebugType.indexes:
        return _indexesUrl;
      case WebDebugType.rules:
        return _rulesUrl;
      case WebDebugType.usage:
        return _usageUrl;
      case WebDebugType.collection:
        return collection != null
            ? '$_firestoreBaseUrl/data/$collection'
            : _firestoreBaseUrl;
      case WebDebugType.document:
        return collection != null && documentId != null
            ? '$_firestoreBaseUrl/data/$collection/$documentId'
            : _firestoreBaseUrl;
      case WebDebugType.general:
      default:
        return _firestoreBaseUrl;
    }
  }
}

enum WebDebugType {
  general,
  indexes,
  rules,
  usage,
  collection,
  document,
}

extension StringCapitalize on String {
  String capitalize() =>
      isNotEmpty ? '${this[0].toUpperCase()}${substring(1)}' : '';
}
