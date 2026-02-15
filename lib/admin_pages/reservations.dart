import 'package:flutter/material.dart';
import '../widgets/admin_sidebar.dart';
import '../repository/ReservationRepository.dart';
import '../data/Reservation.dart';

class AdminReservationsPage extends StatefulWidget {
  const AdminReservationsPage({super.key});

  @override
  State<AdminReservationsPage> createState() => _AdminReservationsPageState();
}

class _AdminReservationsPageState extends State<AdminReservationsPage> {
  // Initializing immediately prevents the Red Screen Null error
  final ReservationRepositoryImpl _reservationRepository = ReservationRepositoryImpl();

  // --- Actions ---

  Future<void> _handleStatusUpdate(String id, String status) async {
    final success = await _reservationRepository.updateReservationStatus(id, status);
    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reservation $status'), backgroundColor: Colors.green),
      );
    }
  }

  void _confirmDeletion(String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Reservation'),
        content: const Text('Are you sure? This will permanently remove the record from the database.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              // Now calling the actual delete method
              final success = await _reservationRepository.deleteReservation(id); 
              if (mounted) {
                Navigator.pop(ctx);
                if (!success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Error: Could not delete'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- UI Helpers ---

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved': return Colors.green;
      case 'completed': return Colors.blue;
      case 'rejected':
      case 'cancelled': return Colors.red;
      case 'pending':
      default: return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isDesktop = constraints.maxWidth > 900;

        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          drawer: !isDesktop ? const Drawer(child: AdminSidePanel()) : null,
          appBar: !isDesktop
              ? AppBar(
                  title: const Text('Manage Reservations'),
                  backgroundColor: const Color(0xFF1565C0),
                  foregroundColor: Colors.white,
                )
              : null,
          body: Row(
            children: [
              if (isDesktop) const SizedBox(width: 280, child: AdminSidePanel()),
              Expanded(
                child: SafeArea(
                  child: Column(
                    children: [
                      _buildHeader(isDesktop),
                      Expanded(
                        child: StreamBuilder<List<Reservation>>(
                          stream: _reservationRepository.getAllReservations(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            if (!snapshot.hasData || snapshot.data!.isEmpty) {
                              return _buildEmptyState();
                            }

                            final list = snapshot.data!;
                            return ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              itemCount: list.length,
                              itemBuilder: (context, index) => _buildCard(list[index]),
                            );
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Reservations', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
          Text('Manage and audit all platform bookings', style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  Widget _buildCard(Reservation r) {
    final color = _getStatusColor(r.status);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(Icons.event, color: color)),
              title: Text(r.propertyTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Client: ${r.clientName}\nDate: ${r.checkInDate.toString().split(' ')[0]}'),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Text(r.status.toUpperCase(), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ),
            const Divider(),
            Row(
              children: [
                if (r.status == 'pending') ...[
                  TextButton.icon(
                    onPressed: () => _handleStatusUpdate(r.id, 'approved'),
                    icon: const Icon(Icons.check, color: Colors.green),
                    label: const Text('Approve', style: TextStyle(color: Colors.green)),
                  ),
                  TextButton.icon(
                    onPressed: () => _handleStatusUpdate(r.id, 'rejected'),
                    icon: const Icon(Icons.close, color: Colors.red),
                    label: const Text('Reject', style: TextStyle(color: Colors.red)),
                  ),
                ],
                const Spacer(),
                IconButton(
                  onPressed: () => _confirmDeletion(r.id),
                  icon: const Icon(Icons.delete_forever_outlined, color: Colors.redAccent),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.calendar_today_outlined, size: 60, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text('No reservations found.', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}