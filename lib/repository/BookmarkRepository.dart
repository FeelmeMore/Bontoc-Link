import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/Bookmark.dart';
import '../helpers/debug_helper.dart';

abstract class BookmarkRepository {
  Future<bool> addBookmark(
      String userId, String propertyId, Map<String, dynamic> propertyData);
  Future<bool> removeBookmark(String userId, String propertyId);
  Future<bool> isBookmarked(String userId, String propertyId);
  Future<List<Bookmark>> getUserBookmarks(String userId);
  Stream<List<Bookmark>> getUserBookmarksStream(String userId);
  Future<int> getBookmarkCount(String userId);
  // Renaming this function would be better, but keeping it as is and adding the logic.
  Future<List<String>> getBookmarkedPropertyIds(String userId);
  Future<bool> toggleBookmark(
      String userId, String propertyId, Map<String, dynamic> propertyData);
  Future<bool> clearAllBookmarks(String userId);
}

class BookmarkRepositoryImpl extends BookmarkRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 🎯 NEW HELPER METHOD: Checks if the property still exists and is not marked as deleted.
  Future<bool> _isPropertyActive(String propertyId) async {
    try {
      final propertyDoc = await _db.collection('Properties').doc(propertyId).get();
      if (!propertyDoc.exists) {
        // Log or handle case where property document is missing
        return false;
      }
      final data = propertyDoc.data();
      // Assume 'isDeleted' flag exists and is false for active properties
      return data != null && (data['isDeleted'] == null || data['isDeleted'] == false);
    } catch (e) {
      print('Error checking property active status for ID $propertyId: $e');
      return false;
    }
  }

  // --- CRUD Methods ---

  @override
  Future<bool> addBookmark(String userId, String propertyId,
      Map<String, dynamic> propertyData) async {
    final stopwatch = Stopwatch()..start();
    
    try {
      DebugHelper.logBookmarkDebug(
        action: 'Adding bookmark',
        userId: userId,
        propertyId: propertyId,
      );
      
      final bookmark = Bookmark.fromProperty(userId, propertyId, propertyData);

      final existing = await _db
          .collection('Bookmarks')
          .where('userId', isEqualTo: userId)
          .where('propertyId', isEqualTo: propertyId)
          .get();

      DebugHelper.logQueryDebug(
        collection: 'Bookmarks',
        query: 'userId == $userId AND propertyId == $propertyId',
        resultCount: existing.docs.length,
      );

      if (existing.docs.isNotEmpty) {
        // If a bookmark exists, reactivate it
        await _db.collection('Bookmarks').doc(existing.docs.first.id).update({
          'isActive': true,
          'dateBookmarked': DateTime.now().toIso8601String(),
        });
        
        DebugHelper.logBookmarkDebug(
          action: 'Updated existing bookmark',
          userId: userId,
          propertyId: propertyId,
          bookmarkId: existing.docs.first.id,
        );
      } else {
        // Create a new bookmark
        final docRef = await _db.collection('Bookmarks').add(bookmark.toJson());
        
        DebugHelper.logBookmarkDebug(
          action: 'Created new bookmark',
          userId: userId,
          propertyId: propertyId,
          bookmarkId: docRef.id,
        );
      }

      // Add Notification
      await _db.collection("Notifications").add({
        'userId': userId,
        'title': 'Property Bookmarked',
        'message': 'You bookmarked "${bookmark.propertyTitle}"',
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'propertyId': propertyId,
        'type': 'bookmark',
      });

      stopwatch.stop();
      DebugHelper.logBookmarkDebug(
        action: 'Bookmark added successfully',
        userId: userId,
        propertyId: propertyId,
      );
      
      return true;
    } catch (e) {
      stopwatch.stop();
      DebugHelper.logBookmarkDebug(
        action: 'Failed to add bookmark',
        userId: userId,
        propertyId: propertyId,
        error: e.toString(),
      );
      print('Error adding bookmark: $e');
      return false;
    }
  }

  @override
  Future<bool> removeBookmark(String userId, String propertyId) async {
    try {
      final bookmarks = await _db
          .collection('Bookmarks')
          .where('userId', isEqualTo: userId)
          .where('propertyId', isEqualTo: propertyId)
          .get();

      // Use batch writes for potentially multiple docs (though there should ideally be one)
      final batch = _db.batch();
      for (var doc in bookmarks.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      return true;
    } catch (e) {
      print('Error removing bookmark: $e');
      return false;
    }
  }

  @override
  Future<bool> isBookmarked(String userId, String propertyId) async {
    try {
      final bookmarks = await _db
          .collection('Bookmarks')
          .where('userId', isEqualTo: userId)
          .where('propertyId', isEqualTo: propertyId)
          .where('isActive', isEqualTo: true)
          .limit(1) // Optimization
          .get();

      // Check if bookmarked AND the property is active
      if (bookmarks.docs.isNotEmpty) {
        return await _isPropertyActive(propertyId);
      }
      return false;
    } catch (e) {
      print('Error checking bookmark status: $e');
      return false;
    }
  }

  // --- Getter Methods (Filtering for Active Properties) ---

  @override
  Future<List<Bookmark>> getUserBookmarks(String userId) async {
    try {
      final snapshot = await _db
          .collection('Bookmarks')
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .orderBy('dateBookmarked', descending: true)
          .get();

      final List<Bookmark> bookmarks = [];
      for (final doc in snapshot.docs) {
        final propertyId = doc.data()['propertyId'].toString();
        // 🎯 LOGIC FIX: Filter out bookmarks for deleted/non-existent properties
        if (await _isPropertyActive(propertyId)) {
          Map<String, dynamic> data = doc.data();
          data['id'] = doc.id;
          bookmarks.add(Bookmark.fromJson(data));
        }
      }
      return bookmarks;
    } catch (e) {
      print('Error getting user bookmarks: $e');
      return [];
    }
  }

  @override
  Stream<List<Bookmark>> getUserBookmarksStream(String userId) {
    return _db
        .collection('Bookmarks')
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .orderBy('dateBookmarked', descending: true)
        .snapshots()
        .asyncMap((snapshot) async { // 🎯 LOGIC FIX: Use asyncMap to filter property status in the stream
      final List<Bookmark> bookmarks = [];
      for (final doc in snapshot.docs) {
        final propertyId = doc.data()['propertyId'].toString();
        if (await _isPropertyActive(propertyId)) {
          Map<String, dynamic> data = doc.data();
          data['id'] = doc.id;
          bookmarks.add(Bookmark.fromJson(data));
        }
      }
      return bookmarks;
    });
  }

  @override
  Future<int> getBookmarkCount(String userId) async {
    try {
      // 🎯 LOGIC FIX: Use the method that filters by active properties
      final activeBookmarks = await getUserBookmarks(userId); 
      return activeBookmarks.length;
    } catch (e) {
      print('Error getting bookmark count: $e');
      return 0;
    }
  }

  @override
  Future<List<String>> getBookmarkedPropertyIds(String userId) async {
    try {
      final snapshot = await _db
          .collection('Bookmarks')
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .get();

      final List<String> propertyIds = [];
      for (final doc in snapshot.docs) {
        final propertyId = doc.data()['propertyId'].toString();
        // 🎯 LOGIC FIX: Filter out IDs for deleted/non-existent properties
        if (await _isPropertyActive(propertyId)) {
          propertyIds.add(propertyId);
        }
      }
      return propertyIds;
    } catch (e) {
      print('Error getting bookmarked property IDs: $e');
      return [];
    }
  }

  // --- Utility Methods ---

  @override
  Future<bool> toggleBookmark(String userId, String propertyId,
      Map<String, dynamic> propertyData) async {
    try {
      // isBookmarked now checks for property active status
      bool isCurrentlyBookmarked = await isBookmarked(userId, propertyId);

      if (isCurrentlyBookmarked) {
        // Remove if currently bookmarked (assuming remove deletes the document)
        return await removeBookmark(userId, propertyId);
      } else {
        // Add if currently not bookmarked
        return await addBookmark(userId, propertyId, propertyData);
      }
    } catch (e) {
      print('Error toggling bookmark: $e');
      return false;
    }
  }

  @override
  Future<bool> clearAllBookmarks(String userId) async {
    try {
      final bookmarks = await _db
          .collection('Bookmarks')
          .where('userId', isEqualTo: userId)
          .get();

      final batch = _db.batch();
      for (var doc in bookmarks.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      return true;
    } catch (e) {
      print('Error clearing all bookmarks: $e');
      return false;
    }
  }

  // Original helper function (kept)
  Future<Map<String, dynamic>?> getPropertyData(String propertyId) async {
    try {
      final propertyDoc =
          await _db.collection('Properties').doc(propertyId).get();
      if (propertyDoc.exists) {
        return propertyDoc.data();
      }
      return null;
    } catch (e) {
      print('Error getting property data: $e');
      return null;
    }
  }
}