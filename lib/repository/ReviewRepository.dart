import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/Reviews.dart';

abstract class ReviewRepository {
  Future<bool> addReview(String propertyId, Review review);
  Future<bool> deleteReview(String propertyId, String reviewId);
  Future<bool> updateReview(String propertyId, String reviewId, Map<String, dynamic> updates);
  Future<List<Review>> getPropertyReviews(String propertyId);
  Stream<List<Review>> getPropertyReviewsStream(String propertyId);
  Future<List<Review>> getAllReviews();
  Stream<List<Review>> getAllReviewsStream();
  Future<bool> flagReview(String propertyId, String reviewId, bool flagged);
  Future<Map<String, dynamic>> getReviewStatistics();
  Future<List<Review>> getReviewsByUser(String userId);
  Future<List<Review>> getRecentReviews({int limit = 10});
}

class ReviewRepositoryImpl extends ReviewRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
Future<bool> addReview(String propertyId, Review review) async {
  try {
    if (review.id.isEmpty) {
      review.id = _db.collection('dummy').doc().id;
    }

    Map<String, dynamic> reviewData = review.toJson();
    reviewData['timestamp'] = FieldValue.serverTimestamp();
    reviewData['flagged'] = reviewData['flagged'] ?? false;

    print('Submitting review: $reviewData'); 

    await _db
        .collection('Properties')
        .doc(propertyId)
        .collection('Reviews')
        .doc(review.id)
        .set(reviewData);

    DocumentSnapshot propertyDoc = await _db.collection('Properties').doc(propertyId).get();
    if (propertyDoc.exists) {
      String ownerId = propertyDoc['OwnerID'] ?? '';
      if (ownerId.isNotEmpty) {
        await _db.collection("Notifications").add({
          'userId': ownerId,
          'title': 'New Review Received',
          'message': '${review.clientName} left a ${review.rating}-star review for "${propertyDoc['Title'] ?? 'Property'}".',
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false,
          'propertyId': propertyId,
          'reviewId': review.id,
          'type': 'review',
        });
      }
    }

    return true;
  } catch (e) {
    print('Error adding review: $e');  
    return false;
  }
}

  @override
  Future<bool> deleteReview(String propertyId, String reviewId) async {
    try {
      await _db.collection('Properties').doc(propertyId).collection('Reviews').doc(reviewId).delete();
      return true;
    } catch (e) {
      print('Error deleting review: $e');
      return false;
    }
  }

  @override
  Future<bool> updateReview(String propertyId, String reviewId, Map<String, dynamic> updates) async {
    try {
      await _db.collection('Properties').doc(propertyId).collection('Reviews').doc(reviewId).update(updates);
      return true;
    } catch (e) {
      print('Error updating review: $e');
      return false;
    }
  }

  @override
  Future<List<Review>> getPropertyReviews(String propertyId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('Properties')
          .doc(propertyId)
          .collection('Reviews')
          .orderBy('timestamp', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Review.fromJson(data);
      }).toList();
    } catch (e) {
      print('Error getting property reviews: $e');
      return [];
    }
  }

  @override
  Stream<List<Review>> getPropertyReviewsStream(String propertyId) {
    return _db
        .collection('Properties')
        .doc(propertyId)
        .collection('Reviews')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data();
        data['id'] = doc.id;
        return Review.fromJson(data);
      }).toList();
    });
  }

  @override
  Future<List<Review>> getAllReviews() async {
    try {
      List<Review> allReviews = [];
      QuerySnapshot propertiesSnapshot = await _db.collection('Properties').get();

      for (QueryDocumentSnapshot propertyDoc in propertiesSnapshot.docs) {
        QuerySnapshot reviewsSnapshot = await _db
            .collection('Properties')
            .doc(propertyDoc.id)
            .collection('Reviews')
            .get();

        for (QueryDocumentSnapshot reviewDoc in reviewsSnapshot.docs) {
          Map<String, dynamic> data = reviewDoc.data() as Map<String, dynamic>;
          data['id'] = reviewDoc.id;
          data['propertyTitle'] = propertyDoc['Title'] ?? 'Unknown Property';
          data['propertyLocation'] = propertyDoc['Location'] ?? '';
          data['propertyImageUrl'] = propertyDoc['ImageUrl'] ?? '';
          allReviews.add(Review.fromJson(data));
        }
      }

      allReviews.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return allReviews;
    } catch (e) {
      print('Error getting all reviews: $e');
      return [];
    }
  }

  @override
  Stream<List<Review>> getAllReviewsStream() {
    return _db.collection('Properties').snapshots().asyncMap((propertiesSnapshot) async {
      List<Review> allReviews = [];

      for (QueryDocumentSnapshot propertyDoc in propertiesSnapshot.docs) {
        QuerySnapshot reviewsSnapshot = await _db
            .collection('Properties')
            .doc(propertyDoc.id)
            .collection('Reviews')
            .get();

        for (QueryDocumentSnapshot reviewDoc in reviewsSnapshot.docs) {
          Map<String, dynamic> data = reviewDoc.data() as Map<String, dynamic>;
          data['id'] = reviewDoc.id;
          data['propertyTitle'] = propertyDoc['Title'] ?? 'Unknown Property';
          data['propertyLocation'] = propertyDoc['Location'] ?? '';
          data['propertyImageUrl'] = propertyDoc['ImageUrl'] ?? '';
          allReviews.add(Review.fromJson(data));
        }
      }

      allReviews.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return allReviews;
    });
  }

  @override
  Future<bool> flagReview(String propertyId, String reviewId, bool flagged) async {
    try {
      await _db.collection('Properties').doc(propertyId).collection('Reviews').doc(reviewId).update({'flagged': flagged});
      return true;
    } catch (e) {
      print('Error flagging review: $e');
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>> getReviewStatistics() async {
    try {
      List<Review> allReviews = await getAllReviews();
      if (allReviews.isEmpty) return {
        'totalReviews': 0,
        'averageRating': 0.0,
        'ratingDistribution': {1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
        'flaggedReviews': 0,
        'recentReviews': 0,
      };

      int totalReviews = allReviews.length;
      double averageRating = allReviews.fold<int>(0, (sum, r) => sum + r.rating) / totalReviews;

      Map<int, int> ratingDistribution = {1:0,2:0,3:0,4:0,5:0};
      int flaggedReviews = 0;
      int recentReviews = 0;
      DateTime thirtyDaysAgo = DateTime.now().subtract(Duration(days:30));

      for (Review r in allReviews) {
        ratingDistribution[r.rating] = (ratingDistribution[r.rating] ?? 0) + 1;
        if (r.flagged) flaggedReviews++;
        DateTime reviewDate = DateTime.tryParse(r.timestamp) ?? DateTime.now();
        if (reviewDate.isAfter(thirtyDaysAgo)) recentReviews++;
      }

      return {
        'totalReviews': totalReviews,
        'averageRating': averageRating,
        'ratingDistribution': ratingDistribution,
        'flaggedReviews': flaggedReviews,
        'recentReviews': recentReviews,
      };
    } catch (e) {
      print('Error getting review statistics: $e');
      return {
        'totalReviews': 0,
        'averageRating': 0.0,
        'ratingDistribution': {1:0,2:0,3:0,4:0,5:0},
        'flaggedReviews': 0,
        'recentReviews': 0,
      };
    }
  }

  @override
  Future<List<Review>> getReviewsByUser(String userId) async {
    try {
      List<Review> userReviews = [];
      QuerySnapshot propertiesSnapshot = await _db.collection('Properties').get();

      for (QueryDocumentSnapshot propertyDoc in propertiesSnapshot.docs) {
        QuerySnapshot reviewsSnapshot = await _db
            .collection('Properties')
            .doc(propertyDoc.id)
            .collection('Reviews')
            .where('clientName', isEqualTo: userId)
            .get();

        for (QueryDocumentSnapshot reviewDoc in reviewsSnapshot.docs) {
          Map<String, dynamic> data = reviewDoc.data() as Map<String, dynamic>;
          data['id'] = reviewDoc.id;
          data['propertyTitle'] = propertyDoc['Title'] ?? 'Unknown Property';
          userReviews.add(Review.fromJson(data));
        }
      }

      userReviews.sort((a,b)=>b.timestamp.compareTo(a.timestamp));
      return userReviews;
    } catch (e) {
      print('Error getting user reviews: $e');
      return [];
    }
  }

  @override
  Future<List<Review>> getRecentReviews({int limit=10}) async {
    try {
      List<Review> allReviews = await getAllReviews();
      return allReviews.take(limit).toList();
    } catch (e) {
      print('Error getting recent reviews: $e');
      return [];
    }
  }
}
