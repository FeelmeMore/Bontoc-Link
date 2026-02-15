import 'package:cloud_firestore/cloud_firestore.dart';

abstract class ProfileRepository {

  Future<Map<String, dynamic>> profileData(String userId);

  Future<bool> updateProfile(String id, Map<String, dynamic> data);
}

class ProfileRepositoryImpl extends ProfileRepository {

  FirebaseFirestore db = FirebaseFirestore.instance;

  @override
  Future<Map<String, dynamic>> profileData(String userId) async {
    try {
      DocumentSnapshot doc = await db.collection('Users').doc(userId).get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      } else {
        print('No such user with ID: $userId');
        return {};
      }
    } catch (e) {
      print('Error fetching profile data: $e');
      return {};
    }
  }

  @override
  Future<bool> updateProfile(String id, Map<String, dynamic> data) async {
    try {
      await db.collection('Users').doc(id).update(data);
      return true;
    } catch (e) {
      print('Error updating profile: $e');
      return false;
    }
  }

}