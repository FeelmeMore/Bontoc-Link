import 'package:cloud_firestore/cloud_firestore.dart';
import 'Reviews.dart'; // Ensure this file exists and contains the Review class

class Property {
  final String id;
  final String title;
  final String type;
  final String price;
  final String location;
  final String description;

  final String? ratePeriod;

  final String imageUrl;
  final List<String> images;
  final List<String> interiorImages;

  // ⭐ BUSINESS PERMIT FIELD (IMAGE / PDF URL)
  final String birDocument;

  final String ownerEmail;
  final String downloadUrl;
  final String propertiesLink;
  final String fileType;

  final double lat;
  final double lng;

  final String ownerId;
  final bool isApproved;
  final bool isPendingApproval;

  List<Review> reviews;
  final List<Map<String, dynamic>>? rooms;

  final String street;
  final String barangay;
  final String municipality;
  final String province;

  final String? contactName;
  final String? contactNumber;
  final String? contactEmail;

  Property({
    required this.id,
    required this.title,
    required this.type,
    required this.price,
    required this.location,
    required this.description,
    required this.imageUrl,
    required this.images,
    required this.interiorImages,
    required this.birDocument,
    required this.ownerEmail,
    required this.downloadUrl,
    required this.propertiesLink,
    required this.fileType,
    required this.lat,
    required this.lng,
    required this.isApproved,
    required this.ownerId,
    this.isPendingApproval = false,
    this.rooms,
    List<Review>? reviews,
    required this.street,
    required this.barangay,
    required this.municipality,
    required this.province,
    this.ratePeriod,
    this.contactName,
    this.contactNumber,
    this.contactEmail,
  }) : reviews = reviews ?? [];

  // -------------------------
  // Helpers
  // -------------------------
  String get coverImage {
    if (images.isNotEmpty) return images.first;
    if (imageUrl.isNotEmpty) return imageUrl;
    return "https://via.placeholder.com/150";
  }

  String? get ownerProfileImage =>
      downloadUrl.isNotEmpty ? downloadUrl : null;

  bool get hasBusinessPermit => birDocument.isNotEmpty;

  // -------------------------
  // FROM JSON
  // -------------------------
  factory Property.fromJson(Map<String, dynamic> json) {
    double safeDouble(dynamic v) => v is num ? v.toDouble() : 0.0;

    return Property(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      type: json['type'] ?? '',
      price: json['price']?.toString() ?? '',
      location: json['location'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      images: List<String>.from(json['images'] ?? []),
      interiorImages: List<String>.from(json['interiorImages'] ?? []),
      birDocument: json['BusinessPermitURL'] ?? json['birDocument'] ?? '',
      ownerEmail: json['ownerEmail'] ?? '',
      downloadUrl: json['downloadUrl'] ?? '',
      propertiesLink: json['propertiesLink'] ?? '',
      fileType: json['fileType'] ?? '',
      // Safe Double parsing
      lat: safeDouble(json['lat'] ?? json['latitude']),
      lng: safeDouble(json['lng'] ?? json['longitude']),
      isApproved: json['isApproved'] ?? false,
      isPendingApproval: json['isPendingApproval'] ?? false,
      ownerId: json['ownerId'] ?? '',
      rooms: (json['rooms'] as List?)
          ?.map((e) => Map<String, dynamic>.from(e))
          .toList(),
      reviews: (json['reviews'] as List? ?? [])
          .map((e) => Review.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      street: json['street'] ?? '',
      barangay: json['barangay'] ?? '',
      municipality: json['municipality'] ?? '',
      province: json['province'] ?? '',
      ratePeriod: json['ratePeriod'],
      contactName: json['contactName'],
      contactNumber: json['contactNumber'],
      contactEmail: json['contactEmail'],
    );
  }

  // -------------------------
  // FROM FIRESTORE SNAPSHOT
  // -------------------------
  factory Property.fromDocumentSnapshot(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    double safeDouble(dynamic v) => v is num ? v.toDouble() : 0.0;

    return Property(
      id: doc.id,
      title: data['title'] ?? data['Title'] ?? '',
      type: data['type'] ?? data['Type'] ?? '',
      price: data['price']?.toString() ?? data['Price']?.toString() ?? '',
      location: data['location'] ?? data['Location'] ?? '',
      description: data['description'] ?? data['Description'] ?? '',
      imageUrl: data['imageUrl'] ?? data['ImageUrl'] ?? '',
      images: List<String>.from(data['images'] ?? []),
      interiorImages: List<String>.from(data['interiorImages'] ?? []),
      birDocument:
          data['BusinessPermitURL'] ?? data['birDocument'] ?? '',
      ownerEmail: data['ownerEmail'] ?? '',
      downloadUrl: data['downloadUrl'] ?? '',
      propertiesLink: data['propertiesLink'] ?? '',
      fileType: data['fileType'] ?? '',
      // Safe Double parsing
      lat: safeDouble(data['lat'] ?? data['latitude']),
      lng: safeDouble(data['lng'] ?? data['longitude']),
      isApproved: data['isApproved'] ?? false,
      isPendingApproval:
          data['isPendingApproval'] ?? data['IsPendingApproval'] ?? false,
      ownerId: data['ownerId'] ?? '',
      rooms: (data['rooms'] as List?)
          ?.map((e) => Map<String, dynamic>.from(e))
          .toList(),
      reviews: [],
      street: data['street'] ?? '',
      barangay: data['barangay'] ?? '',
      municipality: data['municipality'] ?? '',
      province: data['province'] ?? '',
      ratePeriod: data['ratePeriod'],
      contactName: data['contactName'],
      contactNumber: data['contactNumber'],
      contactEmail: data['contactEmail'],
    );
  }

  // -------------------------
  // FROM SNAPSHOT WITH USER (FIXED)
  // -------------------------
  static Future<Property> fromDocumentSnapshotWithUser(
      DocumentSnapshot doc) async {
    FirebaseFirestore db = FirebaseFirestore.instance;
    final raw = doc.data() as Map<String, dynamic>? ?? {};

    // --- ROBUST SAFE PARSING HELPERS ---
    double safeDouble(dynamic v) => v is num ? v.toDouble() : 0.0;
    
    // Safely gets a string even if the value in DB is an int/double
    String safeString(dynamic v) => v?.toString() ?? '';

    // Check both lowercase (standard) and PascalCase (legacy)
    dynamic getVal(String key1, String key2) => raw[key1] ?? raw[key2];

    // 1. Get Owner ID first
    String ownerId = safeString(getVal('ownerId', 'OwnerID'));

    // 2. Fetch User Data
    String ownerEmail = '';
    String downloadUrl = '';
    String fileType = '';

    if (ownerId.isNotEmpty) {
      try {
        final userDoc = await db.collection("Users").doc(ownerId).get();
        if (userDoc.exists) {
          final u = userDoc.data()!;
          ownerEmail = safeString(u['email']);
          downloadUrl = safeString(u['downloadUrl']);
          fileType = safeString(u['fileType']);
        }
      } catch (e) {
        print("Error fetching user for property ${doc.id}: $e");
      }
    }

    // 3. Construct Property
    return Property(
      id: doc.id,
      title: safeString(getVal('title', 'Title')),
      type: safeString(getVal('type', 'Type')),
      price: safeString(getVal('price', 'Price')),
      location: safeString(getVal('location', 'Location')),
      description: safeString(getVal('description', 'Description')),
      imageUrl: safeString(getVal('imageUrl', 'ImageUrl')),
      
      images: List<String>.from(raw['images'] ?? []),
      interiorImages: List<String>.from(raw['interiorImages'] ?? []),
      
      birDocument: raw['BusinessPermitURL'] ?? raw['birDocument'] ?? '',
      
      // User data fetched above
      ownerEmail: ownerEmail,
      downloadUrl: downloadUrl,
      fileType: fileType,
      
      propertiesLink: safeString(getVal('propertiesLink', 'PropertiesLink')),
      
      // Handle Lat/Lng safely
      lat: safeDouble(raw['lat'] ?? raw['latitude']),
      lng: safeDouble(raw['lng'] ?? raw['longitude']),
      
      isApproved: raw['isApproved'] ?? raw['IsApproved'] ?? false,
      isPendingApproval: raw['isPendingApproval'] ?? raw['IsPendingApproval'] ?? false,
      ownerId: ownerId,
      
      // Safely parse rooms map
      rooms: (raw['rooms'] as List?)
          ?.map((e) => Map<String, dynamic>.from(e))
          .toList(),
          
      reviews: [], // Reviews usually fetched separately via subcollection
      
      street: safeString(getVal('street', 'Street')),
      barangay: safeString(getVal('barangay', 'Barangay')),
      municipality: safeString(getVal('municipality', 'Municipality')),
      province: safeString(getVal('province', 'Province')),
      
      ratePeriod: raw['ratePeriod'],
      contactName: safeString(getVal('contactName', 'ContactName')),
      contactNumber: safeString(getVal('contactNumber', 'ContactNumber')),
      contactEmail: safeString(getVal('contactEmail', 'ContactEmail')),
    );
  }

  // -------------------------
  // TO JSON
  // -------------------------
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type,
        'price': price,
        'location': location,
        'description': description,
        'imageUrl': imageUrl,
        'images': images,
        'interiorImages': interiorImages,

        // Consistent key for Business Permit
        'BusinessPermitURL': birDocument,

        'ownerEmail': ownerEmail,
        'downloadUrl': downloadUrl,
        'propertiesLink': propertiesLink,
        'fileType': fileType,
        
        // Save BOTH formats to be safe
        'lat': lat,
        'lng': lng,
        'latitude': lat, 
        'longitude': lng,
        
        'isApproved': isApproved,
        'isPendingApproval': isPendingApproval,
        'ownerId': ownerId,
        'rooms': rooms,
        'reviews': reviews.map((r) => r.toJson()).toList(),
        'street': street,
        'barangay': barangay,
        'municipality': municipality,
        'province': province,
        'ratePeriod': ratePeriod,
        'contactName': contactName,
        'contactNumber': contactNumber,
        'contactEmail': contactEmail,
      };

  double get averageRating {
    if (reviews.isEmpty) return 0.0;
    return reviews.fold<int>(0, (p, r) => p + r.rating) / reviews.length;
  }
}