// lib/admin_pages/admin_reports.dart
import 'package:flutter/material.dart';
import '../widgets/admin_sidebar.dart';
import '../data/Report.dart';
import '../repository/ReportRepository.dart';
import '../data/session.dart';

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key});

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  // 1. GLOBAL KEY TO CONTROL DRAWER
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final ReportRepositoryImpl _reportRepository = ReportRepositoryImpl();
  String _selectedFilter = 'all';
  Map<String, dynamic> _statistics = {};
  bool _isLoadingStats = true;

  @override
  void initState() {
    super.initState();
    print('🚀 AdminReports: Page initialized - Loading initial data...');
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    print('📈 AdminReports: Loading report statistics...');
    try {
      final stats = await _reportRepository.getReportStatistics();
      print(
          '📄 AdminReports: Statistics loaded successfully: ${stats.toString()}');
      setState(() {
        _statistics = stats;
        _isLoadingStats = false;
      });
      print(
          '✅ AdminReports: Statistics state updated - Total: ${stats['totalReports'] ?? 0}, Pending: ${stats['pendingReports'] ?? 0}, High Priority: ${stats['highPriorityReports'] ?? 0}');
    } catch (e) {
      print('❌ AdminReports: Error loading statistics: $e');
      setState(() {
        _isLoadingStats = false;
      });
    }
  }

  Stream<List<Report>> _getFilteredReportsStream() {
    print('🔍 AdminReports: Loading reports for filter: $_selectedFilter');

    switch (_selectedFilter) {
      case 'pending':
        print('📋 AdminReports: Fetching PENDING reports - Filter: pending');
        return _reportRepository.getReportsByStatusStream('pending');
      case 'investigating':
        print(
            '🔎 AdminReports: Fetching INVESTIGATING reports - Filter: investigating');
        return _reportRepository.getReportsByStatusStream('investigating');
      case 'resolved':
        print('✅ AdminReports: Fetching RESOLVED reports - Filter: resolved');
        return _reportRepository.getReportsByStatusStream('resolved');
      case 'high_priority':
        print(
            '🚨 AdminReports: Fetching HIGH PRIORITY reports - Filter: high_priority (fraud/harassment)');
        return _reportRepository.getAllReportsStream().map((reports) {
          final highPriorityReports = reports
              .where((r) =>
                  ['fraud', 'harassment'].contains(r.type.toLowerCase()) &&
                  r.isActive)
              .toList();
          print(
              '📊 AdminReports: Found ${highPriorityReports.length} high priority reports');
          return highPriorityReports;
        });
      default:
        print('📑 AdminReports: Fetching ALL reports - Filter: all');
        return _reportRepository.getAllReportsStream();
    }
  }

  Future<void> _updateReportStatus(String reportId, String status) async {
    print(
        '🔄 AdminReports: Updating report status - ID: ${reportId.substring(0, 8)}..., New Status: $status');
    final user = Session.currentUser;
    final success = await _reportRepository.updateReportStatus(
      reportId,
      status,
      adminId: user?.id,
    );

    if (success) {
      print(
          '✅ AdminReports: Report status updated successfully - ID: ${reportId.substring(0, 8)}..., Status: $status');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report status updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
      print('🔄 AdminReports: Refreshing statistics after status update...');
      _loadStatistics(); // Refresh statistics
    } else {
      print(
          '❌ AdminReports: Failed to update report status - ID: ${reportId.substring(0, 8)}...');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update report status'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showReportDetails(Report report) {
    showDialog(
      context: context,
      builder: (context) => _ReportDetailsDialog(
          report: report, onStatusUpdate: _updateReportStatus),
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isLargeScreen = screenWidth > 800;

    return Scaffold(
      // 2. ATTACH THE KEY
      key: _scaffoldKey,
      backgroundColor: Colors.grey.shade50,
      // 3. ADD DRAWER FOR MOBILE (Using correct class name AdminSidebar)
      drawer: !isLargeScreen ? const AdminSidebar() : null,
      body: Row(
        children: [
          if (isLargeScreen)
            SizedBox(
              width: screenWidth * 0.2,
              child: const AdminSidePanel(),
            ),
          Expanded(
            child: Column(
              children: [
                // Header with logo
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      // 4. ADD MENU BUTTON FOR MOBILE
                      if (!isLargeScreen)
                        IconButton(
                          icon: const Icon(Icons.menu, size: 30, color: Color(0xFF1565C0)),
                          onPressed: () {
                            _scaffoldKey.currentState?.openDrawer();
                          },
                        ),
                      if (!isLargeScreen) const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Reports Management',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1565C0),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Monitor and manage user reports',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Logo in upper right
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/icon/logo.jpeg',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.grey[200],
                                child: const Icon(
                                  Icons.image_not_supported,
                                  color: Colors.grey,
                                  size: 30,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Statistics Cards
                if (!_isLoadingStats) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: _buildStatisticsCards(),
                  ),
                  const SizedBox(height: 24),
                ],

                // Filter Tabs
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _buildFilterTabs(),
                ),
                const SizedBox(height: 16),

                // Reports List
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: StreamBuilder<List<Report>>(
                      stream: _getFilteredReportsStream(),
                      builder: (context, snapshot) {
                        print(
                            '📡 AdminReports: StreamBuilder state: ${snapshot.connectionState}');

                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          print(
                              '⏳ AdminReports: Loading reports for filter: $_selectedFilter...');
                          return const Center(
                              child: CircularProgressIndicator());
                        }

                        if (snapshot.hasError) {
                          print(
                              '❌ AdminReports: Error loading reports: ${snapshot.error}');
                          return Center(
                            child: Text(
                                'Error loading reports: ${snapshot.error}'),
                          );
                        }

                        final reports = snapshot.data ?? [];
                        print(
                            '📈 AdminReports: Received ${reports.length} reports for filter "$_selectedFilter"');

                        if (reports.isNotEmpty) {
                          print('📝 AdminReports: Report details:');
                          for (int i = 0; i < reports.length; i++) {
                            final report = reports[i];
                            print(
                                '   [$i] ID: ${report.id.substring(0, 8)}... | Status: ${report.status} | Type: ${report.type} | Subject: ${report.subject}');
                          }
                        }

                        if (reports.isEmpty) {
                          print(
                              '💭 AdminReports: No reports found for filter: $_selectedFilter');
                          return _buildEmptyState();
                        }

                        return ListView.builder(
                          itemCount: reports.length,
                          itemBuilder: (context, index) {
                            final report = reports[index];
                            return _buildReportCard(report);
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsCards() {
    return SizedBox(
      height: 120,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildStatCard(
            title: 'Total Reports',
            value: '${_statistics['totalReports'] ?? 0}',
            subtitle: '${_statistics['recentReports'] ?? 0} this month',
            icon: Icons.report,
            color: Colors.blue,
          ),
          const SizedBox(width: 16),
          _buildStatCard(
            title: 'Pending',
            value: '${_statistics['pendingReports'] ?? 0}',
            subtitle: 'Awaiting review',
            icon: Icons.pending,
            color: Colors.orange,
          ),
          const SizedBox(width: 16),
          _buildStatCard(
            title: 'Needs Immediate Action',
            value: '${_statistics['highPriorityReports'] ?? 0}',
            subtitle: 'Requires immediate attention',
            icon: Icons.priority_high,
            color: Colors.red,
          ),
          const SizedBox(width: 16),
          _buildStatCard(
            title: 'Resolution Rate',
            value:
                '${(_statistics['resolutionRate'] ?? 0.0).toStringAsFixed(1)}%',
            subtitle: 'Reports resolved',
            icon: Icons.check_circle,
            color: Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2C3E50),
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs() {
    final filters = [
      {'key': 'all', 'label': 'All Reports', 'icon': Icons.list},
      {'key': 'pending', 'label': 'Pending', 'icon': Icons.pending},
      {'key': 'investigating', 'label': 'Under Investigation', 'icon': Icons.search},
      {
        'key': 'high_priority',
        'label': 'Needs Immediate Action',
        'icon': Icons.priority_high
      },
      {'key': 'resolved', 'label': 'Resolved', 'icon': Icons.check_circle},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = _selectedFilter == filter['key'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    filter['icon'] as IconData,
                    size: 16,
                    color: isSelected ? Colors.white : const Color(0xFF1565C0),
                  ),
                  const SizedBox(width: 4),
                  Text(filter['label'] as String),
                ],
              ),
              selected: isSelected,
              onSelected: (selected) {
                print(
                    '💯 AdminReports: Filter changed from "$_selectedFilter" to "${filter['key']}"');
                setState(() {
                  _selectedFilter = filter['key'] as String;
                });
                print(
                    '🔄 AdminReports: Triggering stream reload for filter: $_selectedFilter');
              },
              selectedColor: const Color(0xFF1565C0),
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF1565C0),
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.report_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No reports found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _selectedFilter == 'all'
                ? 'No reports have been submitted yet.'
                : 'No reports match the selected filter.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(Report report) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _showReportDetails(report),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  // Priority and Category
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getPriorityColor(report.priorityLevel)
                          .withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _getPriorityColor(report.priorityLevel)
                            .withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      '${report.priorityLevel} Priority',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _getPriorityColor(report.priorityLevel),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1565C0).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      Report.getCategoryDisplayName(report.category),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Status
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(report.status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _getStatusColor(report.status).withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      report.statusDisplayName,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _getStatusColor(report.status),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Subject and Type
              Text(
                report.subject,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C3E50),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                Report.getTypeDisplayName(report.type),
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),

              // Description Preview
              Text(
                report.description,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF2C3E50),
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),

              // Footer
              Row(
                children: [
                  Icon(
                    Icons.person,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'By ${report.reporterName}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.access_time,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    report.formattedCreatedAt,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),

              // Quick Actions for pending reports
              if (report.isPending) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () =>
                          _updateReportStatus(report.id, 'investigating'),
                      icon: const Icon(Icons.search, size: 16),
                      label: const Text('Investigate'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () =>
                          _updateReportStatus(report.id, 'resolved'),
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('Resolve'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () =>
                          _updateReportStatus(report.id, 'dismissed'),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('Dismiss'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'investigating':
        return Colors.blue;
      case 'resolved':
        return Colors.green;
      case 'dismissed':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }
}

// Report Details Dialog
class _ReportDetailsDialog extends StatelessWidget {
  final Report report;
  final Function(String, String) onStatusUpdate;

  const _ReportDetailsDialog({
    required this.report,
    required this.onStatusUpdate,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.report,
              color: Colors.red,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Report Details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status and Priority
              Row(
                children: [
                  Expanded(
                    child: _buildInfoChip(
                      'Status',
                      report.statusDisplayName,
                      _getStatusColor(report.status),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildInfoChip(
                      'Priority',
                      '${report.priorityLevel} Priority',
                      _getPriorityColor(report.priorityLevel),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Basic Info
              _buildDetailRow('Subject', report.subject),
              _buildDetailRow(
                  'Category', Report.getCategoryDisplayName(report.category)),
              _buildDetailRow('Type', Report.getTypeDisplayName(report.type)),
              _buildDetailRow('Reporter',
                  '${report.reporterName} (${report.reporterEmail})'),
              _buildDetailRow('Submitted',
                  '${report.formattedCreatedAt} (${report.createdAt.day}/${report.createdAt.month}/${report.createdAt.year})'),

              if (report.targetTitle != null) ...[
                _buildDetailRow(
                    'Target', '${report.targetTitle} (${report.targetType})'),
              ],

              const SizedBox(height: 16),

              // Description
              const Text(
                'Description:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1565C0),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Text(
                  report.description,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF2C3E50),
                    height: 1.4,
                  ),
                ),
              ),

              if (report.adminNotes != null) ...[
                const SizedBox(height: 16),
                const Text(
                  'Admin Notes:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1565C0),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Text(
                    report.adminNotes!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF2C3E50),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        if (report.isActive) ...[
          if (!report.isInvestigating)
            ElevatedButton(
              onPressed: () {
                onStatusUpdate(report.id, 'investigating');
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Investigate',
                  style: TextStyle(color: Colors.white)),
            ),
          ElevatedButton(
            onPressed: () {
              onStatusUpdate(report.id, 'resolved');
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Resolve', style: TextStyle(color: Colors.white)),
          ),
          OutlinedButton(
            onPressed: () {
              onStatusUpdate(report.id, 'dismissed');
              Navigator.of(context).pop();
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
            ),
            child: const Text('Dismiss'),
          ),
        ],
      ],
    );
  }

  Widget _buildInfoChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1565C0),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF2C3E50),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'investigating':
        return Colors.blue;
      case 'resolved':
        return Colors.green;
      case 'dismissed':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }
}