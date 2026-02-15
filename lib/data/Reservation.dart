import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:equatable/equatable.dart';

class ReservationConflictException implements Exception {
  final String message;
  ReservationConflictException(this.message);
  @override
  String toString() => message;
}

class Reservation extends Equatable {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String propertyImageUrl;
  final String clientId;
  final String clientEmail;
  final String clientName;
  final String landlordId;
  final String landlordName;
  final String landlordEmail;
  final DateTime reservationDate;
  final DateTime checkInDate;
  final DateTime checkOutDate;
  final int numberOfGuests;
  final double totalAmount;
  final String status;
  final String? roomNumber;
  final bool propertyDeleted;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, dynamic>? metadata;

  Reservation({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.propertyImageUrl,
    required this.clientId,
    required this.clientEmail,
    required this.clientName,
    required this.landlordId,
    required this.landlordName,
    required this.landlordEmail,
    required this.reservationDate,
    required this.checkInDate,
    required this.checkOutDate,
    required this.numberOfGuests,
    required this.totalAmount,
    this.status = 'pending',
    this.roomNumber,
    this.propertyDeleted = false,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.metadata,
  });

  /// --- Safe Property Type Getter ---
  String get propertyType {
    final type = metadata?['propertyType']?.toString().toLowerCase().trim();

    if (type != null && type.isNotEmpty) return type;

    // fallback for old reservations
    if (propertyTitle.toLowerCase().contains('event')) {
      return 'eventspace';
    }

    return 'eventspace'; // default to eventspace
  }

  /// --- Helper Getter for Billing Unit ---
  String get _billingUnit {
    switch (propertyType) {
      case 'boarding':
      case 'apartment':
        return 'month';
      case 'hotel':
        return 'night';
      case 'eventspace':
        return 'day';
      default:
        return 'day'; // no more '/unit'
    }
  }

  /// --- Firestore Factory ---
  factory Reservation.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Reservation(
      id: doc.id,
      propertyId: data['propertyId'] ?? '',
      propertyTitle: data['propertyTitle'] ?? '',
      propertyImageUrl: data['propertyImageUrl'] ?? '',
      clientId: data['clientId'] ?? '',
      clientEmail: data['clientEmail'] ?? '',
      clientName: data['clientName'] ?? '',
      landlordId: data['landlordId'] ?? '',
      landlordName: data['landlordName'] ?? '',
      landlordEmail: data['landlordEmail'] ?? '',
      reservationDate:
          (data['reservationDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      checkInDate:
          (data['checkInDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      checkOutDate:
          (data['checkOutDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      numberOfGuests: data['numberOfGuests'] ?? 1,
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      status: data['status'] ?? 'pending',
      roomNumber: data['roomNumber']?.toString(),
      propertyDeleted: data['propertyDeleted'] ?? false,
      notes: data['notes'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      metadata: (data['metadata'] as Map<String, dynamic>?) ?? {},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'propertyId': propertyId,
      'propertyTitle': propertyTitle,
      'propertyImageUrl': propertyImageUrl,
      'clientId': clientId,
      'clientEmail': clientEmail,
      'clientName': clientName,
      'landlordId': landlordId,
      'landlordName': landlordName,
      'landlordEmail': landlordEmail,
      'reservationDate': Timestamp.fromDate(reservationDate),
      'checkInDate': Timestamp.fromDate(checkInDate),
      'checkOutDate': Timestamp.fromDate(checkOutDate),
      'numberOfGuests': numberOfGuests,
      'totalAmount': totalAmount,
      'status': status,
      'roomNumber': roomNumber,
      'propertyDeleted': propertyDeleted,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'metadata': metadata ?? {},
    };
  }

  /// --- JSON Serialization ---
  factory Reservation.fromJson(Map<String, dynamic> json) {
    return Reservation(
      id: json['id']?.toString() ?? '',
      propertyId: json['propertyId']?.toString() ?? '',
      propertyTitle: json['propertyTitle']?.toString() ?? '',
      propertyImageUrl: json['propertyImageUrl']?.toString() ?? '',
      clientId: json['clientId']?.toString() ?? '',
      clientEmail: json['clientEmail']?.toString() ?? '',
      clientName: json['clientName']?.toString() ?? '',
      landlordId: json['landlordId']?.toString() ?? '',
      landlordName: json['landlordName']?.toString() ?? '',
      landlordEmail: json['landlordEmail']?.toString() ?? '',
      reservationDate:
          DateTime.tryParse(json['reservationDate']?.toString() ?? '') ??
              DateTime.now(),
      checkInDate:
          DateTime.tryParse(json['checkInDate']?.toString() ?? '') ??
              DateTime.now(),
      checkOutDate:
          DateTime.tryParse(json['checkOutDate']?.toString() ?? '') ??
              DateTime.now(),
      numberOfGuests: json['numberOfGuests'] ?? 1,
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      status: json['status']?.toString() ?? 'pending',
      roomNumber: json['roomNumber']?.toString(),
      propertyDeleted: json['propertyDeleted'] ?? false,
      notes: json['notes']?.toString(),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
              DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
              DateTime.now(),
      metadata: (json['metadata'] as Map<String, dynamic>?) ?? {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'propertyId': propertyId,
      'propertyTitle': propertyTitle,
      'propertyImageUrl': propertyImageUrl,
      'clientId': clientId,
      'clientEmail': clientEmail,
      'clientName': clientName,
      'landlordId': landlordId,
      'landlordName': landlordName,
      'landlordEmail': landlordEmail,
      'reservationDate': reservationDate.toIso8601String(),
      'checkInDate': checkInDate.toIso8601String(),
      'checkOutDate': checkOutDate.toIso8601String(),
      'numberOfGuests': numberOfGuests,
      'totalAmount': totalAmount,
      'status': status,
      'roomNumber': roomNumber,
      'propertyDeleted': propertyDeleted,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'metadata': metadata ?? {},
    };
  }

  Reservation copyWith({
    String? id,
    String? propertyId,
    String? propertyTitle,
    String? propertyImageUrl,
    String? clientId,
    String? clientEmail,
    String? clientName,
    String? landlordId,
    String? landlordName,
    String? landlordEmail,
    DateTime? reservationDate,
    DateTime? checkInDate,
    DateTime? checkOutDate,
    int? numberOfGuests,
    double? totalAmount,
    String? status,
    String? roomNumber,
    bool? propertyDeleted,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? metadata,
  }) {
    return Reservation(
      id: id ?? this.id,
      propertyId: propertyId ?? this.propertyId,
      propertyTitle: propertyTitle ?? this.propertyTitle,
      propertyImageUrl: propertyImageUrl ?? this.propertyImageUrl,
      clientId: clientId ?? this.clientId,
      clientEmail: clientEmail ?? this.clientEmail,
      clientName: clientName ?? this.clientName,
      landlordId: landlordId ?? this.landlordId,
      landlordName: landlordName ?? this.landlordName,
      landlordEmail: landlordEmail ?? this.landlordEmail,
      reservationDate: reservationDate ?? this.reservationDate,
      checkInDate: checkInDate ?? this.checkInDate,
      checkOutDate: checkOutDate ?? this.checkOutDate,
      numberOfGuests: numberOfGuests ?? this.numberOfGuests,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      roomNumber: roomNumber ?? this.roomNumber,
      propertyDeleted: propertyDeleted ?? this.propertyDeleted,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      metadata: metadata ?? this.metadata,
    );
  }

  // --- Helper Getters ---
  String get statusDisplayName {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pending Approval';
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      case 'cancelled':
        return 'Cancelled';
      case 'completed':
        return 'Completed';
      default:
        return status.toUpperCase();
    }
  }

  String get formattedCheckInDate => DateFormat('dd/MM/yyyy').format(checkInDate);

  String get formattedCheckOutDate {
    switch (propertyType) {
      case 'boarding':
      case 'apartment':
        return 'N/A (Monthly)';
      default:
        return DateFormat('dd/MM/yyyy').format(checkOutDate);
    }
  }

  String get formattedTotalAmount =>
      '₱${totalAmount.toStringAsFixed(2)} / $_billingUnit';

  String get formattedCreatedAt {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays != 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours != 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes != 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }

  bool get isPending => status.toLowerCase() == 'pending';
  bool get isApproved => status.toLowerCase() == 'approved';
  bool get isRejected => status.toLowerCase() == 'rejected';
  bool get isCancelled => status.toLowerCase() == 'cancelled';
  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isActive => isPending || isApproved;

  String get formattedDuration {
    switch (propertyType) {
      case 'boarding':
      case 'apartment':
        return 'Check-in: $formattedCheckInDate';
      case 'hotel':
      case 'eventspace':
        final difference = checkOutDate.difference(checkInDate).inDays;
        final unit = _billingUnit;
        final count = propertyType == 'hotel' ? difference : difference + 1;
        return '$count $unit${count != 1 ? 's' : ''}';
      default:
        final difference = checkOutDate.difference(checkInDate).inDays;
        return '$difference day${difference != 1 ? 's' : ''}';
    }
  }

  String get displayRoomNumber {
    if (propertyType == 'eventspace') {
      if (isPending || isApproved) {
        return 'Reserved: $formattedCheckInDate to $formattedCheckOutDate';
      } else {
        return 'Available';
      }
    } else {
      if (roomNumber != null && roomNumber!.isNotEmpty) {
        if (isPending || isApproved) {
          return 'Room Reserved';
        } else {
          return 'Room No. $roomNumber - $statusDisplayName';
        }
      } else {
        return statusDisplayName;
      }
    }
  }

  /// --- Firestore Availability Check ---
  static Future<bool> isRoomAvailable({
    required String propertyId,
    String? roomNumber,
    required DateTime checkIn,
    required DateTime checkOut,
  }) async {
    var query = FirebaseFirestore.instance
        .collection('reservations')
        .where('propertyId', isEqualTo: propertyId)
        .where('status', whereIn: ['pending', 'approved']);

    if (roomNumber != null) {
      query = query.where('roomNumber', isEqualTo: roomNumber);
    }

    final snapshot = await query.get();

    for (var doc in snapshot.docs) {
      final res = Reservation.fromFirestore(doc);
      if (checkOut.isAfter(res.checkInDate) &&
          checkIn.isBefore(res.checkOutDate)) {
        return false;
      }
    }

    return true;
  }

  /// --- Create Reservation Safely (with Firestore transaction) ---
  static Future<void> createReservation(Reservation reservation) async {
    final ref =
        FirebaseFirestore.instance.collection('reservations').doc(reservation.id);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final available = await isRoomAvailable(
        propertyId: reservation.propertyId,
        roomNumber: reservation.roomNumber,
        checkIn: reservation.checkInDate,
        checkOut: reservation.checkOutDate,
      );

      if (!available) {
        throw ReservationConflictException(
            'This room is already reserved for the selected dates.');
      }

      final updatedReservation = reservation.copyWith(
        metadata: {
          ...?reservation.metadata,
          'propertyType':
              reservation.metadata?['propertyType']?.toString().toLowerCase() ??
                  'eventspace',
        },
      );

      transaction.set(ref, updatedReservation.toFirestore());
    });
  }

  @override
  List<Object?> get props =>
      [id, propertyId, clientId, checkInDate, checkOutDate, status];
}
