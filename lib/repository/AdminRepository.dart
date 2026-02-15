// repository/AdminRepository.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

abstract class AdminRepository {
  Future<List<Map<String, dynamic>>> getPendingLandlords();
  Future<String> getPermitDownloadUrl(String storagePath);
  Future<void> updateLandlordStatus(String uid, String status);
}

class AdminRepositoryImpl implements AdminRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  @override
  Future<List<Map<String, dynamic>>> getPendingLandlords() async {
    final snapshot = await _firestore
        .collection('landlords')
        .where('approvalStatus', isEqualTo: 'pending')
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  @override
  Future<String> getPermitDownloadUrl(String storagePath) async {
    // SECURITY NOTE: This relies heavily on Firebase Storage Security Rules 
    // to ensure only authenticated Admins can read the file at this path.
    final ref = _storage.ref().child(storagePath);
    return await ref.getDownloadURL();
  }

  @override
  Future<void> updateLandlordStatus(String uid, String status) async {
    if (status != 'approved' && status != 'rejected') {
      throw ArgumentError('Status must be "approved" or "rejected"');
    }

    final bool isApproved = status == 'approved';
    
    await _firestore.collection('landlords').doc(uid).update({
      'approvalStatus': status,
      'isVerified': isApproved,
      'accountStatus': isApproved ? 'active' : 'inactive', 
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }
}