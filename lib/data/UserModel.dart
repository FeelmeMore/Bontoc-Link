import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String email;
  final String firstName;
  final String middleName;
  final String lastName;
  final String nameExtension;
  final String role; // 'client' or 'landlord'
  final bool active;
  final DateTime lastSeen; // Track when user was last active

  UserModel({
    required this.id,
    required this.email,
    required this.firstName,
    required this.middleName,
    required this.lastName,
    required this.nameExtension,
    required this.role,
    this.active = true,
    DateTime? lastSeen,
  }) : lastSeen = lastSeen ?? DateTime.now();

  // FIXED: Changed to a factory constructor named 'fromSnapshot'
  // This matches the call in your RepositoryImpl
  factory UserModel.fromSnapshot(DocumentSnapshot doc) {
    // Safer parsing: read the raw map and use null-aware access so missing
    // fields don't throw on web (DocumentSnapshot.get throws when absent).
    final data = doc.data() as Map<String, dynamic>? ?? {};

    String safeString(dynamic v) => v?.toString() ?? '';

    bool parseActive(dynamic v) {
      if (v == null) return true;
      if (v is bool) return v;
      if (v is String) return v.toLowerCase() == 'true';
      if (v is num) return v != 0;
      return true;
    }

    DateTime parseLastSeen(dynamic v) {
      if (v == null) return DateTime(2025, 1, 1); // Default to system launch date (2025) for users without lastSeen
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      return DateTime(2025, 1, 1);
    }

    return UserModel(
      id: doc.id,
      email: safeString(data['Email']),
      firstName: safeString(data['FirstName']),
      middleName: safeString(data['MiddleInitial']), // DB key: 'MiddleInitial'
      lastName: safeString(data['LastName']),
      nameExtension: safeString(data['NameExtension']),
      role: safeString(data['Role']).isNotEmpty ? safeString(data['Role']) : 'client',
      active: parseActive(data['isActive']),
      lastSeen: parseLastSeen(data['lastSeen']),
    );
  }
}