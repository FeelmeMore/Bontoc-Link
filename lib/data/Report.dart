import 'package:cloud_firestore/cloud_firestore.dart';

class Report {
  final String id;
  final String reporterId; // User who submitted the report
  final String reporterName;
  final String reporterEmail;
  final String category; // 'property', 'user', 'review', 'system', 'other'
  final String
      type; // 'inappropriate_content', 'spam', 'fraud', 'harassment', 'technical_issue', 'other'
  final String subject;
  final String description;
  final String?
      targetId; // ID of the reported item (property ID, user ID, etc.)
  final String? targetType; // 'property', 'user', 'review', etc.
  final String? targetTitle; // Title/name of the reported item
  final String status; // 'pending', 'investigating', 'resolved', 'dismissed'
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? adminNotes; // Admin comments on the report
  final String? adminId; // Admin who handled the report
  final Map<String, dynamic>? metadata; // Additional data

  // Property information (if reporting a property)
  final String? propertyTitle;
  final String? propertyLocation;
  final String? propertyImageUrl;

  Report({
    required this.id,
    required this.reporterId,
    required this.reporterName,
    required this.reporterEmail,
    required this.category,
    required this.type,
    required this.subject,
    required this.description,
    this.targetId,
    this.targetType,
    this.targetTitle,
    this.status = 'pending',
    required this.createdAt,
    required this.updatedAt,
    this.adminNotes,
    this.adminId,
    this.metadata,
    this.propertyTitle,
    this.propertyLocation,
    this.propertyImageUrl,
  });

  factory Report.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Report(
      id: doc.id,
      reporterId: data['reporterId'] ?? '',
      reporterName: data['reporterName'] ?? '',
      reporterEmail: data['reporterEmail'] ?? '',
      category: data['category'] ?? 'other',
      type: data['type'] ?? 'other',
      subject: data['subject'] ?? '',
      description: data['description'] ?? '',
      targetId: data['targetId'],
      targetType: data['targetType'],
      targetTitle: data['targetTitle'],
      status: data['status'] ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      adminNotes: data['adminNotes'],
      adminId: data['adminId'],
      metadata: data['metadata'] as Map<String, dynamic>?,
      propertyTitle: data['propertyTitle'],
      propertyLocation: data['propertyLocation'],
      propertyImageUrl: data['propertyImageUrl'],
    );
  }

  factory Report.fromJson(Map<String, dynamic> json) {
    return Report(
      id: json['id'] ?? '',
      reporterId: json['reporterId'] ?? '',
      reporterName: json['reporterName'] ?? '',
      reporterEmail: json['reporterEmail'] ?? '',
      category: json['category'] ?? 'other',
      type: json['type'] ?? 'other',
      subject: json['subject'] ?? '',
      description: json['description'] ?? '',
      targetId: json['targetId'],
      targetType: json['targetType'],
      targetTitle: json['targetTitle'],
      status: json['status'] ?? 'pending',
      createdAt:
          DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      updatedAt:
          DateTime.parse(json['updatedAt'] ?? DateTime.now().toIso8601String()),
      adminNotes: json['adminNotes'],
      adminId: json['adminId'],
      metadata: json['metadata'] as Map<String, dynamic>?,
      propertyTitle: json['propertyTitle'],
      propertyLocation: json['propertyLocation'],
      propertyImageUrl: json['propertyImageUrl'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'reporterId': reporterId,
      'reporterName': reporterName,
      'reporterEmail': reporterEmail,
      'category': category,
      'type': type,
      'subject': subject,
      'description': description,
      'targetId': targetId,
      'targetType': targetType,
      'targetTitle': targetTitle,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'adminNotes': adminNotes,
      'adminId': adminId,
      'metadata': metadata,
      'propertyTitle': propertyTitle,
      'propertyLocation': propertyLocation,
      'propertyImageUrl': propertyImageUrl,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reporterId': reporterId,
      'reporterName': reporterName,
      'reporterEmail': reporterEmail,
      'category': category,
      'type': type,
      'subject': subject,
      'description': description,
      'targetId': targetId,
      'targetType': targetType,
      'targetTitle': targetTitle,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'adminNotes': adminNotes,
      'adminId': adminId,
      'metadata': metadata,
      'propertyTitle': propertyTitle,
      'propertyLocation': propertyLocation,
      'propertyImageUrl': propertyImageUrl,
    };
  }

  Report copyWith({
    String? id,
    String? reporterId,
    String? reporterName,
    String? reporterEmail,
    String? category,
    String? type,
    String? subject,
    String? description,
    String? targetId,
    String? targetType,
    String? targetTitle,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? adminNotes,
    String? adminId,
    Map<String, dynamic>? metadata,
    String? propertyTitle,
    String? propertyLocation,
    String? propertyImageUrl,
  }) {
    return Report(
      id: id ?? this.id,
      reporterId: reporterId ?? this.reporterId,
      reporterName: reporterName ?? this.reporterName,
      reporterEmail: reporterEmail ?? this.reporterEmail,
      category: category ?? this.category,
      type: type ?? this.type,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      targetId: targetId ?? this.targetId,
      targetType: targetType ?? this.targetType,
      targetTitle: targetTitle ?? this.targetTitle,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      adminNotes: adminNotes ?? this.adminNotes,
      adminId: adminId ?? this.adminId,
      metadata: metadata ?? this.metadata,
      propertyTitle: propertyTitle ?? this.propertyTitle,
      propertyLocation: propertyLocation ?? this.propertyLocation,
      propertyImageUrl: propertyImageUrl ?? this.propertyImageUrl,
    );
  }

  // Helper getters
  String get statusDisplayName {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pending Review';
      case 'investigating':
        return 'Under Investigation';
      case 'resolved':
        return 'Resolved';
      case 'dismissed':
        return 'Dismissed';
      default:
        return status.toUpperCase();
    }
  }

  String get priorityLevel {
    switch (type.toLowerCase()) {
      case 'fraud':
      case 'harassment':
        return 'High';
      case 'inappropriate_content':
      case 'spam':
        return 'Medium';
      case 'technical_issue':
      case 'other':
        return 'Low';
      default:
        return 'Medium';
    }
  }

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
  bool get isInvestigating => status.toLowerCase() == 'investigating';
  bool get isResolved => status.toLowerCase() == 'resolved';
  bool get isDismissed => status.toLowerCase() == 'dismissed';
  bool get isActive => isPending || isInvestigating;

  // Report categories and types
  static const List<String> categories = [
    'property',
    'user',
    'review',
    'system',
    'other'
  ];

  static const Map<String, List<String>> categoryTypes = {
    'property': [
      'inappropriate_content',
      'spam',
      'fraud',
      'incorrect_information',
      'other'
    ],
    'user': ['harassment', 'spam', 'fraud', 'inappropriate_behavior', 'other'],
    'review': [
      'inappropriate_content',
      'spam',
      'fake_review',
      'harassment',
      'other'
    ],
    'system': [
      'technical_issue',
      'bug_report',
      'performance_issue',
      'security_concern',
      'other'
    ],
    'other': ['general_inquiry', 'feature_request', 'complaint', 'other']
  };

  static String getTypeDisplayName(String type) {
    switch (type.toLowerCase()) {
      case 'inappropriate_content':
        return 'Inappropriate Content';
      case 'spam':
        return 'Spam';
      case 'fraud':
        return 'Fraudulent Activity';
      case 'harassment':
        return 'Harassment';
      case 'technical_issue':
        return 'Technical Issue';
      case 'incorrect_information':
        return 'Incorrect Information';
      case 'inappropriate_behavior':
        return 'Inappropriate Behavior';
      case 'fake_review':
        return 'Fake Review';
      case 'bug_report':
        return 'Bug Report';
      case 'performance_issue':
        return 'Performance Issue';
      case 'security_concern':
        return 'Security Concern';
      case 'general_inquiry':
        return 'General Inquiry';
      case 'feature_request':
        return 'Feature Request';
      case 'complaint':
        return 'Complaint';
      case 'other':
        return 'Other';
      default:
        return type.toUpperCase();
    }
  }

  static String getCategoryDisplayName(String category) {
    switch (category.toLowerCase()) {
      case 'property':
        return 'Property';
      case 'user':
        return 'User';
      case 'review':
        return 'Review';
      case 'system':
        return 'System';
      case 'other':
        return 'Other';
      default:
        return category.toUpperCase();
    }
  }
}
