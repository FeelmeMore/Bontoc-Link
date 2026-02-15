import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/UserModel.dart';

class UserRepositoryImpl {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 1. GET ALL USERS (Stream)
  Stream<List<UserModel>> getUserData() {
    // Ensure this matches your collection name ('users' or 'Users')
    // Based on your previous code, you seemed to align on 'Users'
    return _db.collection('Users').snapshots().map((snapshot) {
      print('UserRepository.getUserData: snapshot docs = ${snapshot.docs.length}');
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        print(' - user doc ${doc.id}: Email=${data['Email']} FirstName=${data['FirstName']} Role=${data['Role']} isActive=${data['isActive']}');
      }
      return snapshot.docs.map((doc) {
        return UserModel.fromSnapshot(doc);
      }).toList();
    });
  }

  // 2. UPDATE USER
  Future<void> updateUser(Map<String, dynamic> data) async {
    try {
      String uid = data['id'];
      Map<String, dynamic> updateData = Map.from(data);
      updateData.remove('id'); // Don't save the ID as a field inside the doc

      await _db.collection('Users').doc(uid).update(updateData);
    } catch (e) {
      print("Error updating user: $e");
      rethrow;
    }
  }

  // 3. DELETE USER
  Future<void> deleteUser(String id) async {
    try {
      await _db.collection('Users').doc(id).delete();
    } catch (e) {
      print("Error deleting user: $e");
      rethrow;
    }
  }

  // 4. UPDATE LAST SEEN (called on login/app open)
  Future<void> updateLastSeen(String userId) async {
    try {
      await _db.collection('Users').doc(userId).update({
        'lastSeen': FieldValue.serverTimestamp(),
      });
      print("✅ Updated lastSeen for user: $userId");
    } catch (e) {
      print("❌ Error updating lastSeen: $e");
      // Don't rethrow - this is not critical
    }
  }

  // 5. SET USER OFFLINE (called on logout)
  Future<void> setUserOffline(String userId) async {
    try {
      await _db.collection('Users').doc(userId).update({
        'isActive': false,
        'lastSeen': FieldValue.serverTimestamp(),
      });
      print("✅ Set user offline: $userId");
    } catch (e) {
      print("❌ Error setting user offline: $e");
      // Don't rethrow - this is not critical
    }
  }
}