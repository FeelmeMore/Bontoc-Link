class Bookmark {
  String id;
  String userId;
  String propertyId;
  String propertyTitle;
  String propertyLocation;
  String propertyImageUrl;
  String propertyPrice;
  String propertyType;
  DateTime dateBookmarked;
  bool isActive;

  Bookmark({
    required this.id,
    required this.userId,
    required this.propertyId,
    required this.propertyTitle,
    required this.propertyLocation,
    required this.propertyImageUrl,
    required this.propertyPrice,
    required this.propertyType,
    DateTime? dateBookmarked,
    this.isActive = true,
  }) : dateBookmarked = dateBookmarked ?? DateTime.now();

  factory Bookmark.fromJson(Map<String, dynamic> json) => Bookmark(
        id: json['id']?.toString() ?? '',
        userId: json['userId']?.toString() ?? '',
        propertyId: json['propertyId']?.toString() ?? '',
        propertyTitle: json['propertyTitle']?.toString() ?? '',
        propertyLocation: json['propertyLocation']?.toString() ?? '',
        propertyImageUrl: json['propertyImageUrl']?.toString() ?? '',
        propertyPrice: json['propertyPrice']?.toString() ?? '',
        propertyType: json['propertyType']?.toString() ?? '',
        dateBookmarked: json['dateBookmarked'] != null
            ? DateTime.tryParse(json['dateBookmarked'].toString()) ??
                DateTime.now()
            : DateTime.now(),
        isActive: json['isActive'] ?? true,
      );

  factory Bookmark.fromProperty(
          String userId, String propertyId, Map<String, dynamic> property) =>
      Bookmark(
        id: '${userId}_$propertyId',
        userId: userId,
        propertyId: propertyId,
        propertyTitle: property['title']?.toString() ??
            property['Title']?.toString() ??
            '',
        propertyLocation: property['location']?.toString() ??
            property['Location']?.toString() ??
            '',
        propertyImageUrl: property['imageUrl']?.toString() ??
            property['ImageUrl']?.toString() ??
            '',
        propertyPrice: property['price']?.toString() ??
            property['Price']?.toString() ??
            '',
        propertyType:
            property['type']?.toString() ?? property['Type']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'propertyId': propertyId,
        'propertyTitle': propertyTitle,
        'propertyLocation': propertyLocation,
        'propertyImageUrl': propertyImageUrl,
        'propertyPrice': propertyPrice,
        'propertyType': propertyType,
        'dateBookmarked': dateBookmarked.toIso8601String(),
        'isActive': isActive,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Bookmark &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          propertyId == other.propertyId;

  @override
  int get hashCode => userId.hashCode ^ propertyId.hashCode;
}
