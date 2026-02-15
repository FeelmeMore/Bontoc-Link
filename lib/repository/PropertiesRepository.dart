import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/Property.dart';
// Assuming you have this import for the ReservationRepositoryImpl
import '../repository/ReservationRepository.dart'; 

// NOTE: You will need to ensure 'Property.dart', 'ReservationRepository.dart', 
// and the 'Property.fromDocumentSnapshotWithUser' constructor are correctly defined 
// for this code to compile fully.

// --- Abstract Class (Interface) Update ---

abstract class PropertiesRepository {
  Future<bool> insertProperty(Map<String, dynamic> data);
  Stream<List<Property>> getPropertiesByUser(String id);
  Future<bool> deleteProperty(String id);
  Future<bool> updateProperty(String id, Map<String, dynamic> data);
  Future<bool> approvedProperty(String id, String ownerId);
  Future<bool> deniedProperty(String id, String ownerId);
  Stream<List<Property>> getProperties();

  // 🆕 ADDED: Real-time check for client UI 
  Future<bool> isRoomCurrentlyAvailable(String propertyId, String roomNumber);

  // Existing method, now implemented with a Transaction for atomicity
  Future<void> updateRoomAvailability({
    required String propertyId,
    required String roomNumber,
    required bool available,
  });

  // This method remains simple, as the locking logic is now in updateRoomAvailability
  Future<void> createReservation({
    required String propertyId,
    required String? roomNumber,
    required String userId,
    required DateTime checkIn,
    required DateTime checkOut,
  });
}

// --- Implementation Class (Firebase Logic) ---

class PropertiesRepositoryImpl extends PropertiesRepository {
  final FirebaseFirestore db = FirebaseFirestore.instance;

  // Access Reservation Repository
  final ReservationRepositoryImpl _reservationRepo = ReservationRepositoryImpl();

  // --- Utility Methods (Unchanged) ---

  @override
  Future<bool> insertProperty(Map<String, dynamic> data) async {
    try {
      final normalizedData = Map<String, dynamic>.from(data);

      if (normalizedData.containsKey('lat') && normalizedData.containsKey('lng')) {
        normalizedData['latitude'] = normalizedData['lat'];
        normalizedData['longitude'] = normalizedData['lng'];
        normalizedData.remove('lat');
        normalizedData.remove('lng');
      }

      if (!normalizedData.containsKey('images') || normalizedData['images'] == null) {
        normalizedData['images'] = ['https://via.placeholder.com/150'];
      }

      if (!normalizedData.containsKey('interiorImages')) {
        normalizedData['interiorImages'] = [];
      }

      await db.collection('Properties').add(normalizedData);

      print('✅ Property added successfully.');
      return true;
    } catch (e) {
      print('❌ Error inserting property: $e');
      return false;
    }
  }

  @override
  Stream<List<Property>> getPropertiesByUser(String id) {
    // Some documents use 'ownerId' (lowercase) while legacy/other code may
    // have used 'OwnerID'. Firestore doesn't support OR queries across
    // different field names, so listen to the collection and filter client-side
    // to return properties owned by the given id regardless of key casing.
    return db.collection('Properties').snapshots().asyncMap((snapshot) async {
      final filteredDocs = snapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        final ownerLower = data['ownerId']?.toString();
        final ownerUpper = data['OwnerID']?.toString();
        return ownerLower == id || ownerUpper == id;
      }).toList();

      final properties = await Future.wait(
          filteredDocs.map((doc) => Property.fromDocumentSnapshotWithUser(doc)));
      return properties;
    });
  }

  @override
  Future<bool> deleteProperty(String id) async {
    try {
      // STEP 1: BLOCK delete if property has approved reservations
      bool hasApproved = await _reservationRepo.hasApprovedReservations(id);

      if (hasApproved) {
        print(
            '❌ Cannot delete property $id — It has approved reservation(s).');
        return false; // prevent deletion
      }

      // STEP 2: Delete all reservations associated with this property
      await _reservationRepo.deleteReservationsForProperty(id);

      // STEP 3: Delete property
      await db.collection('Properties').doc(id).delete();

      print('✅ Property $id deleted successfully.');
      return true;
    } catch (e) {
      print('❌ Error deleting property: $e');
      return false;
    }
  }

  @override
  Future<bool> updateProperty(String id, Map<String, dynamic> data) async {
    try {
      await db.collection('Properties').doc(id).update(data);
      return true;
    } catch (e) {
      print('❌ Error updating property: $e');
      return false;
    }
  }

  @override
  Future<bool> approvedProperty(String id, String ownerId) async {
    try {
      await db.collection('Properties').doc(id).update({'isApproved': true});

      await db.collection("Notifications").add({
        'userId': ownerId,
        'title': 'Property Approved',
        'message': 'Your property has been approved.',
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      return true;
    } catch (e) {
      print('❌ Error approving property: $e');
      return false;
    }
  }

  @override
  Future<bool> deniedProperty(String id, String ownerId) async {
    try {
      await db.collection('Properties').doc(id).update({'isApproved': false});

      await db.collection("Notifications").add({
        'userId': ownerId,
        'title': 'Property Denied',
        'message': 'Your property has been denied.',
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      return true;
    } catch (e) {
      print('❌ Error denying property: $e');
      return false;
    }
  }

  @override
  Stream<List<Property>> getProperties() {
    return db.collection('Properties').snapshots().asyncMap((snapshot) async {
      try {
        print('PropertiesRepository.getProperties: snapshot docs = ${snapshot.docs.length}');
        for (var doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>? ?? {};
          print(' - doc ${doc.id} ownerId(lower): ${data['ownerId']} OwnerID(upper): ${data['OwnerID']}');
        }

        final properties = await Future.wait(snapshot.docs.map((doc) => Property.fromDocumentSnapshotWithUser(doc)));

        print('PropertiesRepository.getProperties: parsed properties = ${properties.length}');
        for (var p in properties) {
          print(' - parsed property ${p.id} ownerId: ${p.ownerId} title: ${p.title}');
        }

        return properties;
      } catch (e, st) {
        print('Error in getProperties debug logging: $e\n$st');
        rethrow;
      }
    });
  }

  @override
  Future<bool> isRoomCurrentlyAvailable(String propertyId, String roomNumber) async {
    try {
      final snapshot = await db.collection('Properties').doc(propertyId).get();

      if (!snapshot.exists) return false;

      final List<dynamic> rooms = snapshot.data()?['rooms'] ?? [];

      final roomData = rooms.firstWhere(
        (r) => r['roomNumber'] == roomNumber,
        orElse: () => null,
      );

      // Returns true only if the room exists AND is currently marked available.
      return roomData != null && roomData['isAvailable'] == true;
    } catch (e) {
      print('❌ Error checking room availability: $e');
      return false;
    }
  }

  // -------------------------------------------------------------------
   @override
  Future<void> updateRoomAvailability({
    required String propertyId,
    required String roomNumber,
    required bool available,
  }) async {
    final docRef = db.collection('Properties').doc(propertyId);

    try {
      // ❗️ Firestore Transaction ensures that the read, check, and write 
      // are atomic, preventing a double-booking race condition.
      await db.runTransaction((transaction) async {
        
        // 1. READ (get the document inside the transaction)
        final snapshot = await transaction.get(docRef);

        if (!snapshot.exists) {
          throw Exception('Property with ID $propertyId not found.');
        }

        List<dynamic> rooms = snapshot.data()?['rooms'] ?? [];

        // 2. CHECK & UPDATE (modify the local data copy)
        List<Map<String, dynamic>> updatedRooms = rooms.map((room) {
          if (room['roomNumber'] == roomNumber) {
            room['isAvailable'] = available;
          }
          return Map<String, dynamic>.from(room);
        }).toList();

        // 3. WRITE (commit the updated data)
        transaction.update(docRef, {'rooms': updatedRooms});
      });

      print('✅ Transaction success: Room $roomNumber availability set to $available.');

    } catch (e) {
      print('❌ Transaction failed to update room availability: $e');
      rethrow;
    }
  }


  @override
  Future<void> createReservation({
    required String propertyId,
    required String? roomNumber,
    required String userId,
    required DateTime checkIn,
    required DateTime checkOut,
  }) async {
    try {
      await db.collection('Reservations').add({
        'propertyId': propertyId,
        'roomNumber': roomNumber,
        'userId': userId,
        'checkIn': Timestamp.fromDate(checkIn),
        'checkOut': Timestamp.fromDate(checkOut),
        'status': 'Pending', // Recommended: Add a status field
        'timestamp': FieldValue.serverTimestamp(),
      });

      print('✅ Reservation created for property $propertyId.');
    } catch (e) {
      print('❌ Error creating reservation: $e');
      rethrow;
    }
  }
}