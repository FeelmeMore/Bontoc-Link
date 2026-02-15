import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../widgets/landlord_sidebar.dart';
import '../repository/ReservationRepository.dart';
import '../data/Reservation.dart';
import '../data/session.dart';

class LandlordReservations extends StatefulWidget {
  const LandlordReservations({super.key});

  @override
  State<LandlordReservations> createState() => _LandlordReservationsState();
}

class _LandlordReservationsState extends State<LandlordReservations>
    with SingleTickerProviderStateMixin {
  final ReservationRepositoryImpl _reservationRepository =
      ReservationRepositoryImpl();
  late TabController _tabController;
  String _selectedFilter = 'pending';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ---------------- UPDATE RESERVATION STATUS ----------------
  Future<void> _updateReservationStatus(
      Reservation reservation, String newStatus) async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    String? reason;

    try {
      // Handle cancellation for approved reservations
      if (newStatus == 'cancelled' && reservation.isApproved) {
        reason = await _showCancellationDialog();
        if (reason == null) return; // user chose to keep
      }

      // Handle rejection for pending reservations
      if (newStatus == 'rejected') {
        reason = await _showReasonDialog('Reject');
        if (reason == null) return;
      }

      // Update status in repository
      final success = await _reservationRepository.updateReservationStatus(
        reservation.id,
        newStatus,
        notes: reason,
      );

      if (!success || !mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update reservation'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Send push notification to client
      try {
        final callable = FirebaseFunctions.instance
            .httpsCallable('sendClientStatusUpdateNotification');

        final result = await callable.call({
          'clientId': reservation.clientId,
          'propertyTitle': reservation.propertyTitle,
          'status': newStatus,
          'reason': reason ?? '',
        });

        print('Push notification sent: ${result.data}');
      } catch (e, stack) {
        print('Error sending notification: $e\n$stack');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to send notification to client'),
            backgroundColor: Colors.orange,
          ),
        );
      }

      // Refresh UI
      setState(() {});

      // Show feedback
      String verb = newStatus;
      Color color = Colors.blue;
      switch (newStatus) {
        case 'approved':
          verb = 'approved';
          color = Colors.green;
          break;
        case 'rejected':
          verb = 'rejected';
          color = Colors.red;
          break;
        case 'cancelled':
          verb = 'cancelled';
          color = Colors.orange;
          break;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Reservation $verb successfully'),
          backgroundColor: color,
        ),
      );
    } finally {
      // Close loading dialog
      if (mounted) Navigator.pop(context);
    }
  }

  // ---------------- REASON DIALOG ----------------
  Future<String?> _showReasonDialog(String action) async {
    final reasonController = TextEditingController();
    final Color buttonColor = action == 'Reject' ? Colors.red : Colors.orange;

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$action Reservation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Please provide a reason for ${action.toLowerCase()}ing this reservation:',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Reason for ${action.toLowerCase()}ing...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              final reason = reasonController.text.trim();
              if (reason.isNotEmpty) {
                Navigator.pop(context, reason);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Please provide a reason for ${action.toLowerCase()}'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: buttonColor),
            child: Text(action, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ---------------- CANCELLATION DIALOG ----------------
  Future<String?> _showCancellationDialog() async {
    final reasonController = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Reservation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Do you want to cancel this reservation or keep it?',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Reason for cancellation...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null), // Keep reservation
            child: const Text('Keep Reservation'),
          ),
          ElevatedButton(
            onPressed: () {
              final reason = reasonController.text.trim();
              if (reason.isNotEmpty) {
                Navigator.pop(context, reason); // Cancel reservation
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please provide a reason for cancellation'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text(
              'Cancel Reservation',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- FILTER RESERVATIONS ----------------
  List<Reservation> _filterReservations(List<Reservation> allReservations) {
    final visibleReservations =
        allReservations.where((r) => r.propertyDeleted == false).toList();

    switch (_selectedFilter) {
      case 'pending':
        return visibleReservations.where((r) => r.isPending).toList();
      case 'approved':
        return visibleReservations.where((r) => r.isApproved).toList();
      case 'rejected':
        return visibleReservations.where((r) => r.isRejected).toList();
      case 'all':
      default:
        return visibleReservations
            .where((r) =>
                r.isPending || r.isApproved || r.isRejected || r.isCancelled)
            .toList();
    }
  }

  // ---------------- BUILD UI ----------------
  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    // Breakpoint > 900 for persistent sidebar
    bool isLargeScreen = screenWidth > 900;
    final currentUser = Session.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please login to view reservations')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      // 1. Drawer for mobile
      drawer: !isLargeScreen ? const Drawer(child: LandlordSidePanel()) : null,
      // 2. AppBar for mobile
      appBar: !isLargeScreen
          ? AppBar(
              backgroundColor: const Color(0xFF1565C0),
              title: const Text('Reservations',
                  style: TextStyle(color: Colors.white)),
              iconTheme: const IconThemeData(color: Colors.white),
            )
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 3. Persistent Sidebar for Desktop
          if (isLargeScreen)
            const SizedBox(width: 260, child: LandlordSidePanel()),
          
          // 4. Content Area
          Expanded(
            child: Column(
              children: [
                _buildHeader(screenWidth), // Pass width for responsiveness
                _buildFilterTabs(),
                Expanded(
                  child: StreamBuilder<List<Reservation>>(
                    stream: _reservationRepository
                        .getLandlordReservations(currentUser.id),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return _buildErrorState(
                            'Error loading reservations: ${snapshot.error}');
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildLoadingState();
                      }

                      final allReservations = snapshot.data ?? [];
                      final filteredReservations =
                          _filterReservations(allReservations);

                      if (filteredReservations.isEmpty) {
                        return _buildEmptyState();
                      }

                      return _buildReservationsList(filteredReservations);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- WIDGET BUILDERS ----------------
  Widget _buildHeader(double screenWidth) {
    bool isSmallScreen = screenWidth < 600;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      // Use Column for small screens to stack items, Row for larger
      child: isSmallScreen
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1565C0).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.business_center,
                        color: Color(0xFF1565C0),
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Property Reservations',
                            style: TextStyle(
                              fontSize: 20, // Slightly smaller on mobile
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1565C0),
                            ),
                          ),
                          Text(
                            'Manage requests',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildStatsCard(fullWidth: true),
              ],
            )
          : Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1565C0).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.business_center,
                    color: Color(0xFF1565C0),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Property Reservations',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1565C0),
                        ),
                      ),
                      Text(
                        'Manage reservation requests for your properties',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatsCard(),
              ],
            ),
    );
  }

  Widget _buildStatsCard({bool fullWidth = false}) {
    return FutureBuilder<Map<String, int>>(
      future: _reservationRepository.getReservationStats(
        Session.currentUser!.id,
        isLandlord: true,
      ),
      builder: (context, snapshot) {
        final stats = snapshot.data ?? {'pending': 0, 'total': 0};

        return Container(
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1565C0).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: const Color(0xFF1565C0).withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Text(
                '${stats['pending'] ?? 0}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1565C0),
                ),
              ),
              const Text(
                'Pending',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterTabs() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        onTap: (index) {
          setState(() {
            switch (index) {
              case 0:
                _selectedFilter = 'pending';
                break;
              case 1:
                _selectedFilter = 'approved';
                break;
              case 2:
                _selectedFilter = 'rejected';
                break;
              case 3:
                _selectedFilter = 'all';
                break;
            }
          });
        },
        tabs: const [
          Tab(text: 'Pending'),
          Tab(text: 'Approved'),
          Tab(text: 'Rejected'),
          Tab(text: 'All'),
        ],
        labelColor: const Color(0xFF1565C0),
        unselectedLabelColor: Colors.grey,
        indicatorColor: const Color(0xFF1565C0),
        isScrollable: true,
      ),
    );
  }

  Widget _buildReservationsList(List<Reservation> reservations) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: reservations.length,
      itemBuilder: (context, index) {
        final reservation = reservations[index];
        return _buildReservationCard(reservation);
      },
    );
  }

  Widget _buildReservationCard(Reservation reservation) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            // Property Image + Info
            Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
                image: DecorationImage(
                  image: NetworkImage(reservation.propertyImageUrl),
                  fit: BoxFit.cover,
                  onError: (exception, stackTrace) {},
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.7),
                    ],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        reservation.propertyTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _buildStatusChip(reservation.status),
                          const Spacer(),
                          Text(
                            reservation.formattedTotalAmount,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: const Color(0xFF1565C0),
                          child: Text(
                            reservation.clientName.isNotEmpty
                                ? reservation.clientName[0].toUpperCase()
                                : 'C',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reservation.clientName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                reservation.clientEmail,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: _buildDetailItem(
                          icon: Icons.login,
                          label: 'Check-in',
                          value: reservation.formattedCheckInDate,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildDetailItem(
                          icon: Icons.logout,
                          label: 'Check-out',
                          value: reservation.formattedCheckOutDate,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDetailItem(
                          icon: Icons.people,
                          label: 'Guests',
                          value: '${reservation.numberOfGuests}',
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildDetailItem(
                          icon: Icons.access_time,
                          label: 'Duration',
                          value: reservation.formattedDuration,
                        ),
                      ),
                    ],
                  ),

                  if (reservation.notes != null &&
                      reservation.notes!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reservation.isCancelled
                                ? 'Cancellation Reason:'
                                : 'Notes:',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            reservation.notes!,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (reservation.isPending || reservation.isApproved) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (reservation.isPending)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _updateReservationStatus(
                                  reservation, 'rejected'),
                              icon: const Icon(Icons.close, color: Colors.red),
                              label: const Text('Reject',
                                  style: TextStyle(color: Colors.red)),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.red),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        if (reservation.isPending)
                          const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _updateReservationStatus(
                                reservation,
                                reservation.isPending
                                    ? 'approved'
                                    : 'cancelled'),
                            icon: Icon(
                                reservation.isPending
                                    ? Icons.check
                                    : Icons.cancel,
                                color: Colors.white),
                            label: Text(
                                reservation.isPending
                                    ? 'Approve'
                                    : 'Cancel Reservation',
                                style: const TextStyle(color: Colors.white)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: reservation.isPending
                                  ? Colors.green
                                  : Colors.orange,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem(
      {required IconData icon, required String label, required String value}) {
    return Row(
      children: [
        Icon(icon, color: Colors.blue),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              Text(value, 
                  style: const TextStyle(fontSize: 14),
                  overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(String status) {
    Color bgColor;
    switch (status) {
      case 'approved':
        bgColor = Colors.green;
        break;
      case 'rejected':
        bgColor = Colors.red;
        break;
      case 'pending':
        bgColor = Colors.orange;
        break;
      case 'cancelled':
        bgColor = Colors.grey;
        break;
      default:
        bgColor = Colors.blue;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.toUpperCase(),
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildErrorState(String message) {
    return Center(child: Text(message));
  }

  Widget _buildEmptyState() {
    return const Center(child: Text('No reservations found.'));
  }
}