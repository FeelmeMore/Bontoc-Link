class Review {
  String id;
  String propertyId;
  String clientName;
  int rating;
  String comment;
  String timestamp;
  bool flagged;

  // Additional property information (populated when needed)
  String? propertyTitle;
  String? propertyLocation;
  String? propertyImageUrl;

  Review({
    required this.id,
    required this.propertyId,
    required this.clientName,
    required this.rating,
    required this.comment,
    String? timestamp,
    this.flagged = false,
    this.propertyTitle,
    this.propertyLocation,
    this.propertyImageUrl,
  }) : timestamp = timestamp ?? DateTime.now().toIso8601String();

  factory Review.fromJson(Map<String, dynamic> j) => Review(
        id: j['id']?.toString() ?? '',
        propertyId: j['propertyId']?.toString() ?? '',
        clientName: j['clientName']?.toString() ?? '',
        rating: j['rating'] is int
            ? j['rating']
            : int.tryParse(j['rating'].toString()) ?? 0,
        comment: j['comment']?.toString() ?? '',
        timestamp:
            j['timestamp']?.toString() ?? DateTime.now().toIso8601String(),
        flagged: j['flagged'] ?? false,
        propertyTitle: j['propertyTitle']?.toString(),
        propertyLocation: j['propertyLocation']?.toString(),
        propertyImageUrl: j['propertyImageUrl']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'propertyId': propertyId,
        'clientName': clientName,
        'rating': rating,
        'comment': comment,
        'timestamp': timestamp,
        'flagged': flagged,
        if (propertyTitle != null) 'propertyTitle': propertyTitle,
        if (propertyLocation != null) 'propertyLocation': propertyLocation,
        if (propertyImageUrl != null) 'propertyImageUrl': propertyImageUrl,
      };
}
