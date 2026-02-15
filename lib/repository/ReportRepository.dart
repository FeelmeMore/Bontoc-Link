import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/Report.dart';

abstract class ReportRepository {
  Future<bool> submitReport(Report report);
  Future<bool> updateReportStatus(String reportId, String status,
      {String? adminNotes, String? adminId});
  Future<bool> deleteReport(String reportId);
  Future<Report?> getReport(String reportId);
  Stream<List<Report>> getAllReportsStream();
  Stream<List<Report>> getReportsByStatusStream(String status);
  Stream<List<Report>> getReportsByCategoryStream(String category);
  Future<List<Report>> getReportsByUser(String userId);
  Future<Map<String, dynamic>> getReportStatistics();
  Future<List<Report>> getRecentReports({int limit = 10});
}

class ReportRepositoryImpl extends ReportRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'Reports';

  @override
  Future<bool> submitReport(Report report) async {
    try {
      final docRef = _firestore.collection(_collection).doc();
      final reportWithId = report.copyWith(id: docRef.id);

      await docRef.set(reportWithId.toFirestore());

      await _createAdminNotification(reportWithId);

      print('Report submitted successfully: ${docRef.id}');
      return true;
    } catch (e) {
      print('Error submitting report: $e');
      return false;
    }
  }

  @override
  Future<bool> updateReportStatus(String reportId, String status,
      {String? adminNotes, String? adminId}) async {
    try {
      final updateData = {
        'status': status,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };

      if (adminNotes != null) {
        updateData['adminNotes'] = adminNotes;
      }

      if (adminId != null) {
        updateData['adminId'] = adminId;
      }

      await _firestore.collection(_collection).doc(reportId).update(updateData);

      print('Report status updated successfully: $reportId');
      return true;
    } catch (e) {
      print('Error updating report status: $e');
      return false;
    }
  }

  @override
  Future<bool> deleteReport(String reportId) async {
    try {
      await _firestore.collection(_collection).doc(reportId).delete();
      print('Report deleted successfully: $reportId');
      return true;
    } catch (e) {
      print('Error deleting report: $e');
      return false;
    }
  }

  @override
  Future<Report?> getReport(String reportId) async {
    try {
      final doc = await _firestore.collection(_collection).doc(reportId).get();
      if (doc.exists) {
        return Report.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error fetching report: $e');
      return null;
    }
  }

  @override
  Stream<List<Report>> getAllReportsStream() {
    print('📑 ReportRepository: Setting up stream for ALL reports');
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final reports =
          snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList();
      print(
          '📑 ReportRepository: Retrieved ${reports.length} total reports from Firestore');
      return reports;
    });
  }

  @override
  Stream<List<Report>> getReportsByStatusStream(String status) {
    print(
        '📊 ReportRepository: Setting up stream for reports with status: $status');
    return _firestore
        .collection(_collection)
        .where('status', isEqualTo: status)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final reports =
          snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList();
      print(
          '📊 ReportRepository: Retrieved ${reports.length} reports with status "$status" from Firestore');
      if (reports.isNotEmpty) {
        print('📝 ReportRepository: Status "$status" reports:');
        for (int i = 0; i < reports.length; i++) {
          final report = reports[i];
          print(
              '   [$i] ID: ${report.id.substring(0, 8)}... | Type: ${report.type} | Subject: ${report.subject}');
        }
      }
      return reports;
    });
  }

  @override
  Stream<List<Report>> getReportsByCategoryStream(String category) {
    return _firestore
        .collection(_collection)
        .where('category', isEqualTo: category)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList());
  }

  @override
  Future<List<Report>> getReportsByUser(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_collection)
          .where('reporterId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList();
    } catch (e) {
      print('Error fetching user reports: $e');
      return [];
    }
  }

  @override
  Future<Map<String, dynamic>> getReportStatistics() async {
    print('📈 ReportRepository: Fetching report statistics from Firestore...');
    try {
      final snapshot = await _firestore.collection(_collection).get();
      final reports =
          snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList();

      print(
          '📈 ReportRepository: Processing ${reports.length} reports for statistics');

      final totalReports = reports.length;
      final pendingReports = reports.where((r) => r.status == 'pending').length;
      final investigatingReports =
          reports.where((r) => r.status == 'investigating').length;
      final resolvedReports =
          reports.where((r) => r.status == 'resolved').length;
      final dismissedReports =
          reports.where((r) => r.status == 'dismissed').length;

      print(
          '📈 ReportRepository: Status breakdown - Total: $totalReports, Pending: $pendingReports, Investigating: $investigatingReports, Resolved: $resolvedReports, Dismissed: $dismissedReports');

      final categoryBreakdown = <String, int>{};
      for (final category in Report.categories) {
        categoryBreakdown[category] =
            reports.where((r) => r.category == category).length;
      }

      final typeBreakdown = <String, int>{};
      final allTypes =
          Report.categoryTypes.values.expand((types) => types).toSet();
      for (final type in allTypes) {
        typeBreakdown[type] = reports.where((r) => r.type == type).length;
      }

      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      final recentReports =
          reports.where((r) => r.createdAt.isAfter(thirtyDaysAgo)).length;

      final highPriorityReports = reports
          .where((r) =>
              ['fraud', 'harassment'].contains(r.type.toLowerCase()) &&
              r.isActive)
          .length;

      print(
          '📈 ReportRepository: Recent reports (30 days): $recentReports, High priority: $highPriorityReports');

      final stats = {
        'totalReports': totalReports,
        'pendingReports': pendingReports,
        'investigatingReports': investigatingReports,
        'resolvedReports': resolvedReports,
        'dismissedReports': dismissedReports,
        'categoryBreakdown': categoryBreakdown,
        'typeBreakdown': typeBreakdown,
        'recentReports': recentReports,
        'highPriorityReports': highPriorityReports,
        'resolutionRate':
            totalReports > 0 ? (resolvedReports / totalReports * 100) : 0.0,
      };

      print('✅ ReportRepository: Statistics calculated successfully: $stats');
      return stats;
    } catch (e) {
      print('❌ ReportRepository: Error fetching report statistics: $e');
      return {};
    }
  }

  @override
  Future<List<Report>> getRecentReports({int limit = 10}) async {
    try {
      final snapshot = await _firestore
          .collection(_collection)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList();
    } catch (e) {
      print('Error fetching recent reports: $e');
      return [];
    }
  }

  Future<void> _createAdminNotification(Report report) async {
    try {
      await _firestore.collection('Notifications').add({
        'userId': 'admin', 
        'title': 'New Report Submitted',
        'message':
            'A new ${report.category} report has been submitted: ${report.subject}',
        'type': 'report',
        'targetId': report.id,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'priority': report.priorityLevel.toLowerCase(),
      });
      print('Admin notification created for report: ${report.id}');
    } catch (e) {
      print('Error creating admin notification: $e');
    }
  }

  Future<List<Report>> searchReports(String query) async {
    try {
      final snapshot = await _firestore.collection(_collection).get();
      final reports =
          snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList();

      final lowercaseQuery = query.toLowerCase();
      return reports
          .where((report) =>
              report.subject.toLowerCase().contains(lowercaseQuery) ||
              report.description.toLowerCase().contains(lowercaseQuery) ||
              report.reporterName.toLowerCase().contains(lowercaseQuery) ||
              (report.targetTitle?.toLowerCase().contains(lowercaseQuery) ??
                  false))
          .toList();
    } catch (e) {
      print('Error searching reports: $e');
      return [];
    }
  }

  Future<List<Report>> getReportsByDateRange(
      DateTime startDate, DateTime endDate) async {
    try {
      final snapshot = await _firestore
          .collection(_collection)
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList();
    } catch (e) {
      print('Error fetching reports by date range: $e');
      return [];
    }
  }

  Future<bool> bulkUpdateReports(List<String> reportIds, String status,
      {String? adminNotes, String? adminId}) async {
    try {
      final batch = _firestore.batch();
      final updateData = {
        'status': status,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };

      if (adminNotes != null) {
        updateData['adminNotes'] = adminNotes;
      }

      if (adminId != null) {
        updateData['adminId'] = adminId;
      }

      for (final reportId in reportIds) {
        final docRef = _firestore.collection(_collection).doc(reportId);
        batch.update(docRef, updateData);
      }

      await batch.commit();
      print('Bulk update completed for ${reportIds.length} reports');
      return true;
    } catch (e) {
      print('Error in bulk update: $e');
      return false;
    }
  }
}
