import 'package:file_picker/file_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

abstract class RegisterRepository {
  Future<void> registerClient(Map<String, dynamic> userData);
  Future<void> registerLandlord(
    Map<String, dynamic> userData,
    PlatformFile permitOrTinFile,
  );
}

class RegisterRepositoryImpl implements RegisterRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  @override
  Future<void> registerClient(Map<String, dynamic> userData) async {
    await _firestore.collection('users').doc(userData['uid']).set({
      ...userData,
      'role': 'client',
      'status': 'approved',
      'isVerified': true,
      'accountStatus': 'active',
      'registrationDate': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> registerLandlord(
    Map<String, dynamic> userData,
    PlatformFile permitOrTinFile,
  ) async {
    final uid = userData['uid'];
    final fileName = permitOrTinFile.name;
    final storagePath = 'landlord_documents/$uid/$fileName';

    if (permitOrTinFile.bytes == null) {
      throw Exception('File data is missing.');
    }

    // Upload document to Firebase Storage
    final ref = _storage.ref().child(storagePath);
    await ref.putData(permitOrTinFile.bytes!);

    // Get downloadable URL
    final downloadUrl = await ref.getDownloadURL();

    // Save landlord info to Firestore as pending
    final landlordData = {
      ...userData,
      'role': 'landlord',
      'status': 'pending',          // Pending until admin approves
      'isVerified': false,
      'accountStatus': 'inactive',
      'permitOrTinUrl': downloadUrl, // For document preview
      'registrationDate': FieldValue.serverTimestamp(),
    };

    await _firestore.collection('users').doc(uid).set(landlordData);
  }
}
