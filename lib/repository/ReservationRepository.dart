import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../data/Reservation.dart';
import '../helpers/debug_helper.dart';
import '../helpers/web_debug_helper.dart';
import 'PropertiesRepository.dart'; 

// --- ReservationRepository (Abstract Class) ---
abstract class ReservationRepository {
  Future<String?> createReservation(Reservation reservation);
  Stream<List<Reservation>> getClientReservations(String clientId);
  Stream<List<Reservation>> getLandlordReservations(String landlordId);
  Stream<List<Reservation>> getAllReservations();
  Future<bool> updateReservationStatus(String reservationId, String status, {String? notes});
  Future<bool> cancelReservation(String reservationId, String reason);
  
  // FIXED: Added missing delete method to interface
  Future<bool> deleteReservation(String reservationId); 
  
  Future<Reservation?> getReservationById(String reservationId);
  Stream<List<Reservation>> getPropertyReservations(String propertyId);
  Future<bool> checkDateAvailability(String propertyId, DateTime checkIn, DateTime checkOut,
      {String? excludeReservationId});
  Future<Map<String, int>> getReservationStats(String userId, {bool isLandlord = false});
  Future<void> deleteReservationsForProperty(String propertyId);
  Future<bool> hasApprovedReservations(String propertyId); 
  Future<bool> hasApprovedReservationsForRoom(String propertyId, String roomNumber);
  Future<bool> isRoomAvailableForDates(String propertyId, String roomNumber, DateTime checkIn, DateTime checkOut);
  Future<void> notifyLandlordOnReservation({required String landlordId, required String propertyTitle, required String clientName});
  Stream<List<Map<String, dynamic>>> getUserNotifications(String userId);
  Future<void> markNotificationAsRead(String notificationId);

  Future<List<Reservation>> cleanupExpiredReservationsAndUnlockRooms(
    String propertyId,
    PropertiesRepositoryImpl propertiesRepository, 
  );
}

// --- ReservationRepositoryImpl (Implementation) ---
class ReservationRepositoryImpl implements ReservationRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  static const String _reservationsCollection = 'Reservations';
  static const String _propertiesCollection = 'Properties';
  static const String _notificationsCollection = 'Notifications';

  void _logDebug(String action, Map<String, dynamic> data) {
    if (kIsWeb) {
      WebDebugHelper.logChatDebugWeb(action: action, data: data);
    } else {
      DebugHelper.logChatDebug(action: action, data: data);
    }
  }

  // 🔔 Notify Landlord
  @override
  Future<void> notifyLandlordOnReservation({
    required String landlordId,
    required String propertyTitle,
    required String clientName,
  }) async {
    try {
      const functionName = 'sendReservationNotification';
      final data = {
        'landlordId': landlordId,
        'propertyTitle': propertyTitle,
        'clientName': clientName,
      };
      await _functions.httpsCallable(functionName).call(data);
      print('✅ Notification request sent to landlord: $landlordId');
    } catch (e) {
      print('⚠️ Failed to trigger landlord notification: $e');
    }
  }

  // 🔔 Notify Client on Status Update
  Future<void> _notifyClientOnStatusUpdate(Reservation reservation, String status) async {
    try {
      const functionName = 'sendClientStatusUpdateNotification';
      final data = {
        'clientId': reservation.clientId,
        'propertyTitle': reservation.propertyTitle,
        'status': status,
      };
      await _functions.httpsCallable(functionName).call(data);

      await _firestore.collection(_notificationsCollection).add({
        'userId': reservation.clientId,
        'title': 'Reservation ${status[0].toUpperCase()}${status.substring(1)}',
        'body': 'Your reservation for ${reservation.propertyTitle} is now $status.',
        'reservationId': reservation.id,
        'createdAt': Timestamp.now(),
        'read': false,
      });

      print('✅ Notification saved for client: ${reservation.clientId}');
    } catch (e) {
      print('⚠️ Failed to notify client: $e');
    }
  }

  @override
  Future<List<Reservation>> cleanupExpiredReservationsAndUnlockRooms(
    String propertyId,
    PropertiesRepositoryImpl propertiesRepository, 
  ) async {
    final now = DateTime.now();
    final expiredReservations = <Reservation>[];

    try {
      final querySnapshot = await _firestore
          .collection(_reservationsCollection)
          .where('propertyId', isEqualTo: propertyId)
          .where('status', whereIn: ['pending', 'approved']) 
          .where('checkOutDate', isLessThan: now) 
          .get();
      
      final batch = _firestore.batch();
      
      for (var doc in querySnapshot.docs) {
        final reservation = Reservation.fromFirestore(doc).copyWith(id: doc.id);
        
        batch.update(doc.reference, {
          'status': 'completed',
          'updatedAt': Timestamp.now(),
        });
        
        if (reservation.roomNumber != null && reservation.roomNumber!.isNotEmpty) {
          await propertiesRepository.updateRoomAvailability(
            propertyId: propertyId,
            roomNumber: reservation.roomNumber!,
            available: true,
          );
          print('🔑 Room ${reservation.roomNumber} for Property $propertyId unlocked.');
        }
        
        expiredReservations.add(reservation);
      }
      
      await batch.commit();
      print('✅ ${expiredReservations.length} expired reservations cleaned up.');
      
      return expiredReservations;

    } catch (e) {
      print('❌ DATABASE ERROR during cleanup: $e');
      if (kDebugMode) rethrow; 
      return []; 
    }
  }

  // ------------------- STREAM HELPER -------------------
  // FIXED: field and value are now optional to support "getAllReservations"
  Stream<List<Reservation>> _getReservationsStream({
    String? field,
    String? value,
    String orderByField = 'createdAt',
    bool descending = true,
  }) {
    final now = DateTime.now(); 

    Query query = _firestore.collection(_reservationsCollection);
    
    // Apply filter only if provided
    if (field != null && value != null) {
      query = query.where(field, isEqualTo: value);
    }

    return query
        .orderBy(orderByField, descending: descending)
        .snapshots()
        .handleError((e) => print('❌ Stream error: $e'))
        .asyncMap((snapshot) async {
      final List<Reservation> reservations = [];
      for (var doc in snapshot.docs) {
        try {
          final reservation = Reservation.fromFirestore(doc).copyWith(id: doc.id); 
          bool propertyDeleted = false;

          final propertyDoc = await _firestore.collection(_propertiesCollection).doc(reservation.propertyId).get();
          if (!propertyDoc.exists || propertyDoc.data()?['isDeleted'] == true) {
            propertyDeleted = true;
          }
          
          String displayStatus = reservation.status;
          if (reservation.status == 'approved' && reservation.checkOutDate.isBefore(now)) {
            displayStatus = 'completed';
          }

          reservations.add(
            reservation.copyWith(
              propertyDeleted: propertyDeleted,
              status: displayStatus, 
            ),
          );
        } catch (e) {
          print('❌ Failed parsing reservation ${doc.id}: $e');
        }
      }
      return reservations;
    });
  }

  @override
  Stream<List<Reservation>> getClientReservations(String clientId) =>
      _getReservationsStream(field: 'clientId', value: clientId);

  @override
  Stream<List<Reservation>> getLandlordReservations(String landlordId) =>
      _getReservationsStream(field: 'landlordId', value: landlordId);

  @override
  Stream<List<Reservation>> getPropertyReservations(String propertyId) =>
      _getReservationsStream(field: 'propertyId', value: propertyId, orderByField: 'checkInDate', descending: false);

  // FIXED: Now uses the robust stream helper so completed logic applies to admin list
  @override
  Stream<List<Reservation>> getAllReservations() => _getReservationsStream();

  // ------------------- CRUD Methods -------------------

  // FIXED: Added missing deleteReservation implementation
  @override
  Future<bool> deleteReservation(String reservationId) async {
    try {
      await _firestore.collection(_reservationsCollection).doc(reservationId).delete();
      print('✅ Reservation permanently deleted from database.');
      return true;
    } catch (e) {
      print('❌ Failed to delete reservation: $e');
      return false;
    }
  }

  @override
  Future<String?> createReservation(Reservation reservation) async {
    try {
      _logDebug('Creating reservation', {
        'propertyId': reservation.propertyId,
        'clientId': reservation.clientId,
        'checkIn': reservation.checkInDate.toIso8601String(),
        'checkOut': reservation.checkOutDate.toIso8601String(),
      });

      final bool isRoomBased = reservation.roomNumber != null && reservation.roomNumber!.isNotEmpty;

      final bool isAvailable = isRoomBased
          ? await isRoomAvailableForDates(
                reservation.propertyId,
                reservation.roomNumber!,
                reservation.checkInDate,
                reservation.checkOutDate,
              )
          : await checkDateAvailability(
                reservation.propertyId,
                reservation.checkInDate,
                reservation.checkOutDate,
              );

      if (!isAvailable) {
        print('❌ Dates not available for ${isRoomBased ? 'room ${reservation.roomNumber}' : 'property'}: ${reservation.propertyId}');
        return null;
      }

      final reservationData = reservation.toFirestore();
      reservationData['createdAt'] = FieldValue.serverTimestamp();
      reservationData['updatedAt'] = FieldValue.serverTimestamp();

      final docRef = await _firestore.collection(_reservationsCollection).add(reservationData);
      print('✅ Reservation created with ID: ${docRef.id}');

      await notifyLandlordOnReservation(
        landlordId: reservation.landlordId,
        propertyTitle: reservation.propertyTitle,
        clientName: reservation.clientName,
      );

      return docRef.id;
    } catch (e, st) {
      print('❌ Failed to create reservation: $e\n$st');
      if (kDebugMode) rethrow;
      return null;
    }
  }

  @override
  Future<bool> updateReservationStatus(String reservationId, String status, {String? notes}) async {
    try {
      final reservationBeforeUpdate = await getReservationById(reservationId);
      if (reservationBeforeUpdate == null) return false;

      final updateData = {
        'status': status,
        'updatedAt': Timestamp.now(),
        if (notes != null) 'notes': notes,
      };

      await _firestore.collection(_reservationsCollection).doc(reservationId).update(updateData);
      print('✅ Reservation status updated: $reservationId -> $status');

      await _notifyClientOnStatusUpdate(reservationBeforeUpdate, status);

      return true;
    } catch (e) {
      print('❌ Error updating reservation status: $e');
      return false;
    }
  }

  @override
  Future<bool> cancelReservation(String reservationId, String reason) async {
    return updateReservationStatus(reservationId, 'cancelled', notes: reason);
  }

  @override
  Future<Reservation?> getReservationById(String reservationId) async {
    try {
      final doc = await _firestore.collection(_reservationsCollection).doc(reservationId).get();
      if (!doc.exists) return null;
      return Reservation.fromFirestore(doc).copyWith(id: doc.id);
    } catch (e) {
      print('❌ Error getting reservation: $e');
      return null;
    }
  }

  @override
  Future<bool> checkDateAvailability(String propertyId, DateTime checkIn, DateTime checkOut, {String? excludeReservationId}) async {
    try {
      final query = await _firestore
          .collection(_reservationsCollection)
          .where('propertyId', isEqualTo: propertyId)
          .where('status', whereIn: ['pending', 'approved'])
          .get();

      for (final doc in query.docs) {
        if (excludeReservationId != null && doc.id == excludeReservationId) continue;

        final reservation = Reservation.fromFirestore(doc);
        if (checkIn.isBefore(reservation.checkOutDate) && checkOut.isAfter(reservation.checkInDate)) {
          return false;
        }
      }
      return true;
    } catch (e) {
      print('❌ Error checking property date availability: $e');
      return false;
    }
  }

  @override
  Future<bool> isRoomAvailableForDates(String propertyId, String roomNumber, DateTime checkIn, DateTime checkOut) async {
    try {
      final query = await _firestore
          .collection(_reservationsCollection)
          .where('propertyId', isEqualTo: propertyId)
          .where('roomNumber', isEqualTo: roomNumber)
          .where('status', whereIn: ['pending', 'approved'])
          .get();

      for (final doc in query.docs) {
        final reservation = Reservation.fromFirestore(doc);
        if (checkIn.isBefore(reservation.checkOutDate) && checkOut.isAfter(reservation.checkInDate)) {
          return false;
        }
      }
      return true;
    } catch (e) {
      print('❌ Error checking room availability: $e');
      return false;
    }
  }

  @override
  Future<Map<String, int>> getReservationStats(String userId, {bool isLandlord = false}) async {
    try {
      final field = isLandlord ? 'landlordId' : 'clientId';
      final query = await _firestore.collection(_reservationsCollection).where(field, isEqualTo: userId).get();

      final stats = {'total': 0, 'pending': 0, 'approved': 0, 'rejected': 0, 'cancelled': 0, 'completed': 0};
      final now = DateTime.now(); 

      for (final doc in query.docs) {
        final reservation = Reservation.fromFirestore(doc);
        String currentStatus = reservation.status;
        
        if (reservation.status == 'approved' && reservation.checkOutDate.isBefore(now)) {
            currentStatus = 'completed';
        }

        stats['total'] = (stats['total'] ?? 0) + 1;
        stats[currentStatus] = (stats[currentStatus] ?? 0) + 1;
      }
      return stats;
    } catch (e) {
      print('❌ Error getting reservation stats: $e');
      return {'total': 0, 'pending': 0, 'approved': 0, 'rejected': 0, 'cancelled': 0, 'completed': 0};
    }
  }

  @override
  Future<void> deleteReservationsForProperty(String propertyId) async {
    try {
      final querySnapshot = await _firestore.collection(_reservationsCollection).where('propertyId', isEqualTo: propertyId).get();
      if (querySnapshot.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (var doc in querySnapshot.docs) batch.delete(doc.reference);
      await batch.commit();
      print('✅ Deleted all reservations for property $propertyId.');
    } catch (e) {
      print('❌ Failed to delete reservations for property $propertyId: $e');
    }
  }

  @override
  Future<bool> hasApprovedReservations(String propertyId) async {
    try {
      final query = await _firestore.collection(_reservationsCollection)
          .where('propertyId', isEqualTo: propertyId)
          .where('status', whereIn: ['approved', 'pending'])
          .get();
      return query.docs.isNotEmpty;
    } catch (e) {
      print('❌ Error checking for active reservations: $e');
      return false;
    }
  }

  @override
  Future<bool> hasApprovedReservationsForRoom(String propertyId, String roomNumber) async {
    try {
      final query = await _firestore.collection(_reservationsCollection)
          .where('propertyId', isEqualTo: propertyId)
          .where('roomNumber', isEqualTo: roomNumber)
          .where('status', whereIn: ['approved', 'pending'])
          .get();
      return query.docs.isNotEmpty;
    } catch (e) {
      print('❌ Error checking for active room reservations: $e');
      return false;
    }
  }

  @override
  Stream<List<Map<String, dynamic>>> getUserNotifications(String userId) {
    return _firestore.collection(_notificationsCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList());
  }

  @override
  Future<void> markNotificationAsRead(String notificationId) async {
    await _firestore.collection(_notificationsCollection).doc(notificationId).update({'read': true});
  }
}