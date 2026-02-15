import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../widgets/client_sidebar.dart';
import '../repository/ReservationRepository.dart';
import '../data/Reservation.dart';
import '../data/session.dart';
import 'package:url_launcher/url_launcher.dart';

class ClientReservations extends StatefulWidget {
  const ClientReservations({super.key});

  @override
  State<ClientReservations> createState() => _ClientReservationsState();
}

class _ClientReservationsState extends State<ClientReservations>
    with SingleTickerProviderStateMixin {
  final ReservationRepositoryImpl _reservationRepository =
      ReservationRepositoryImpl();
  late TabController _tabController;
  String _selectedFilter = 'all';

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

  Future<void> _sendEmailToLandlord({
    required String landlordEmail,
    required String subject,
    required String body,
  }) async {
    try {
      final Uri emailUri = Uri(
        scheme: 'mailto',
        path: landlordEmail,
        queryParameters: {'subject': subject, 'body': body},
      );
      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri);
      } else {
        throw 'Cannot launch email client';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open email app. Please send email manually.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _cancelReservation(Reservation reservation) async {
    final reason = await _showCancelDialog();
    if (reason != null) {
      final success =
          await _reservationRepository.cancelReservation(reservation.id, reason);

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reservation cancelled successfully. The property owner has been notified.'),
            backgroundColor: Colors.green,
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to cancel reservation'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<String?> _showCancelDialog() async {
    final reasonController = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Reservation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Are you sure you want to cancel this reservation? Please provide a reason:',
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
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep Reservation'),
          ),
          ElevatedButton(
            onPressed: () {
              final reason = reasonController.text.trim();
              if (reason.isNotEmpty) {
                Navigator.pop(context, reason);
                reasonController.clear();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please provide a reason for cancellation'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Cancel Reservation',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  List<Reservation> _filterReservations(List<Reservation> allReservations) {
    final nonDeletedReservations =
        allReservations.where((r) => !r.propertyDeleted).toList();

    switch (_selectedFilter) {
      case 'pending':
        return nonDeletedReservations.where((r) => r.isPending).toList();
      case 'approved':
        return nonDeletedReservations.where((r) => r.isApproved).toList();
      case 'cancelled':
        return nonDeletedReservations.where((r) => r.isCancelled).toList();
      case 'all':
      default:
        return nonDeletedReservations
            .where((r) =>
                r.isPending ||
                r.isApproved ||
                r.isCancelled ||
                r.isRejected ||
                r.isCompleted)
            .toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = Session.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please login to view your reservations')),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isDesktop = screenWidth > 900;

        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          drawer: !isDesktop ? const Drawer(child: ClientSidePanel()) : null,
          appBar: !isDesktop
              ? AppBar(
                  title: const Text('My Reservations'),
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1565C0),
                  elevation: 0,
                )
              : null,
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isDesktop)
                const SizedBox(
                  width: 280,
                  child: ClientSidePanel(),
                ),
              Expanded(
                child: SafeArea(
                  child: Column(
                    children: [
                      _buildHeader(isDesktop),
                      _buildFilterTabs(isDesktop),
                      Expanded(
                        child: StreamBuilder<List<Reservation>>(
                          stream: _reservationRepository
                              .getClientReservations(currentUser.id),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return _buildErrorState('Error: ${snapshot.error}');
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

                            return _buildReservationsGrid(
                                filteredReservations, screenWidth);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(bool isDesktop) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isDesktop ? 32 : 20),
      decoration: const BoxDecoration(color: Colors.white),
      child: Row(
        children: [
          Icon(Icons.calendar_month, color: const Color(0xFF1565C0), size: 30.sp),
          const SizedBox(width: 16),
          const Text(
            'My Reservations',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1565C0)),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs(bool isDesktop) {
    return Container(
      color: Colors.white,
      width: double.infinity,
      alignment: isDesktop ? Alignment.centerLeft : Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 600 : double.infinity),
        child: TabBar(
          controller: _tabController,
          isScrollable: !isDesktop,
          onTap: (index) {
            setState(() {
              _selectedFilter = ['all', 'pending', 'approved', 'cancelled'][index];
            });
          },
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Cancelled'),
          ],
          labelColor: const Color(0xFF1565C0),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF1565C0),
        ),
      ),
    );
  }

  Widget _buildReservationsGrid(List<Reservation> reservations, double width) {
    // Dynamic columns: Laptop (3), Tablet (2), Phone (1)
    int crossAxisCount = width > 1200 ? 3 : (width > 700 ? 2 : 1);
    
    return GridView.builder(
      padding: EdgeInsets.all(20.r),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 20,
        mainAxisSpacing: 20,
        mainAxisExtent: 440, // Keeps cards uniform and not too "tall"
      ),
      itemCount: reservations.length,
      itemBuilder: (context, index) {
        return _buildReservationCard(reservations[index]);
      },
    );
  }

  Widget _buildReservationCard(Reservation reservation) {
    final isPropertyActive = reservation.propertyTitle.isNotEmpty;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image Header
          Stack(
            children: [
              Container(
                height: 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  image: isPropertyActive
                      ? DecorationImage(
                          image: NetworkImage(reservation.propertyImageUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: _buildStatusChip(reservation.status),
              ),
            ],
          ),
          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reservation.propertyTitle,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  reservation.formattedTotalAmount,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1565C0)),
                ),
                const Divider(height: 24),
                _buildInfoRow(Icons.login, 'Check-in', reservation.formattedCheckInDate),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.logout, 'Check-out', reservation.formattedCheckOutDate),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.people, 'Guests', '${reservation.numberOfGuests}'),
                
                const SizedBox(height: 16),
                if (!reservation.isCompleted &&
                    !reservation.isRejected &&
                    !reservation.isCancelled &&
                    !reservation.isApproved)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _cancelReservation(reservation),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade50,
                        foregroundColor: Colors.red,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        side: BorderSide(color: Colors.red.shade200),
                      ),
                      child: const Text('Cancel Reservation'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Text('$label: ', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'pending': color = Colors.orange; break;
      case 'approved': color = Colors.green; break;
      case 'rejected': color = Colors.red; break;
      case 'completed': color = Colors.blue; break;
      default: color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
      ),
      child: Text(
        status.toUpperCase(),
        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildLoadingState() => const Center(child: CircularProgressIndicator());

  Widget _buildEmptyState() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, size: 80.r, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text('No reservations found', style: TextStyle(fontSize: 18, color: Colors.grey)),
          ],
        ),
      );

  Widget _buildErrorState(String error) => Center(child: Text(error, style: const TextStyle(color: Colors.red)));
}