import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/admin_sidebar.dart';
import '../data/session.dart';
import '../repository/PropertiesRepository.dart';
import '../repository/ReservationRepository.dart';
import '../repository/UserRepository.dart';
import '../repository/ReportRepository.dart';
import '../data/Reservation.dart'; // Ensure this is imported for the Reservation model
import 'admin_properties.dart';
import 'admin_reports.dart';
import 'users.dart';
import 'reservations.dart';
import 'admin_landlords.dart';

class MonthlyData {
  final int month;
  final int count;
  MonthlyData(this.month, this.count);
}

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  final PropertiesRepositoryImpl _propertiesRepository = PropertiesRepositoryImpl();
  final ReservationRepositoryImpl _reservationRepository = ReservationRepositoryImpl();
  final UserRepositoryImpl _userRepository = UserRepositoryImpl();
  final ReportRepositoryImpl _reportRepository = ReportRepositoryImpl();

  int _totalProperties = 0;
  int _pendingProperties = 0;
  int _totalUsers = 0;
  
  // Initialize with default values to avoid '0' flickering or null errors
  Map<String, int> _reservationStats = {
    'total': 0, 'pending': 0, 'approved': 0, 'rejected': 0, 'completed': 0
  };
  Map<String, dynamic> _reportStats = {};
  bool _isLoading = true;

  List<MonthlyData> _monthlyUsers = [];
  List<MonthlyData> _monthlyReservations = [];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      // 1. Properties Stream
      _propertiesRepository.getProperties().listen((properties) {
        if (mounted) {
          setState(() {
            _totalProperties = properties.length;
            _pendingProperties = properties.where((p) => !p.isApproved).length;
          });
        }
      });

      // 2. Users Stream
      _userRepository.getUserData().listen((users) {
        if (mounted) setState(() => _totalUsers = users.length);
      });

      // 3. Reservations Stream - FIXED LOGIC
      _reservationRepository.getAllReservations().listen((reservations) {
        // Calculate stats based on the string status returned by Repository
        final stats = {
          'total': reservations.length,
          'pending': reservations.where((r) => r.status.toLowerCase() == 'pending').length,
          'approved': reservations.where((r) => r.status.toLowerCase() == 'approved').length,
          'rejected': reservations.where((r) => r.status.toLowerCase() == 'rejected').length,
          'completed': reservations.where((r) => r.status.toLowerCase() == 'completed').length,
        };

        // Monthly counts for Graph (Current Year only)
        final now = DateTime.now();
        final counts = List<int>.filled(12, 0);
        for (final r in reservations) {
          // Ensure we don't crash if createdAt is null or year mismatch
          if (r.createdAt.year == now.year) {
            counts[r.createdAt.month - 1]++;
          }
        }
        
        if (mounted) {
          setState(() {
            _reservationStats = stats;
            _monthlyReservations = List.generate(12, (i) => MonthlyData(i + 1, counts[i]));
          });
        }
      });

      // 4. Reports and Users Growth
      final reportStats = await _reportRepository.getReportStatistics();
      await _computeMonthlyUsers();

      if (mounted) {
        setState(() {
          _reportStats = reportStats;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Dashboard Load Error: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _computeMonthlyUsers() async {
    try {
      final firestore = FirebaseFirestore.instance;
      final year = DateTime.now().year;
      final counts = List<int>.filled(12, 0);
      final collections = ['Users', 'users'];
      for (final col in collections) {
        final snapshot = await firestore.collection(col).get();
        for (var doc in snapshot.docs) {
          final data = doc.data();
          dynamic ts = data['registrationDate'] ?? data['createdAt'] ?? data['timestamp'];
          DateTime? dt;
          if (ts is Timestamp) dt = ts.toDate();
          else if (ts is String) dt = DateTime.tryParse(ts);
          if (dt != null && dt.year == year) counts[dt.month - 1]++;
        }
      }
      if (mounted) {
        setState(() => _monthlyUsers = List.generate(12, (i) => MonthlyData(i + 1, counts[i])));
      }
    } catch (e) {
      debugPrint('Error computing users: $e');
    }
  }

  void _navigateToPage(Widget page) {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isMobile = constraints.maxWidth < 650;
        bool isDesktop = constraints.maxWidth >= 1100;

        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          resizeToAvoidBottomInset: true, 
          drawer: !isDesktop ? const Drawer(child: AdminSidePanel()) : null,
          appBar: !isDesktop
              ? AppBar(
                  title: const Text('Admin Dashboard'),
                  backgroundColor: const Color(0xFF1565C0),
                  foregroundColor: Colors.white,
                  elevation: 0,
                )
              : null,
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isDesktop)
                  const SizedBox(width: 280, child: AdminSidePanel()),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.all(isMobile ? 16 : 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildWelcomeHeader(Session.currentUser, isMobile),
                        const SizedBox(height: 32),
                        _buildStatsOverview(constraints.maxWidth),
                        const SizedBox(height: 32),
                        _buildMonthlyGraphs(constraints.maxWidth),
                        const SizedBox(height: 32),
                        _buildQuickActions(isMobile),
                        const SizedBox(height: 40), 
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWelcomeHeader(user, bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 20 : 32),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF1976D2)]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('SYSTEM STATUS', style: TextStyle(color: Colors.white70, letterSpacing: 1.1, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            'Welcome, ${user?.displayName ?? 'Admin'}!',
            style: TextStyle(
              color: Colors.white,
              fontSize: isMobile ? 22 : 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsOverview(double width) {
    int crossAxisCount = width < 600 ? 1 : (width < 1200 ? 2 : 4);
    double aspectRatio = width < 600 ? 2.5 : 1.4;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Key Metrics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
        const SizedBox(height: 16),
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else
          GridView.count(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: aspectRatio,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _buildStatCard('Total Properties', '$_totalProperties', '$_pendingProperties pending', Icons.home, Colors.blue, () => _navigateToPage(const AdminPropertiesPage())),
              _buildStatCard('Active Users', '$_totalUsers', 'Total registered', Icons.people, Colors.green, () => _navigateToPage(const AdminUsersPage())),
              // Use reservationStats calculated from the stream
              _buildStatCard('Reservations', '${_reservationStats['total']}', '${_reservationStats['pending']} pending', Icons.calendar_month, Colors.orange, () => _navigateToPage(const AdminReservationsPage())),
              _buildStatCard('System Reports', '${_reportStats['totalReports'] ?? 0}', '${_reportStats['pendingReports'] ?? 0} open', Icons.report, Colors.red, () => _navigateToPage(const AdminReportsPage())),
            ],
          ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.1)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 12),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.blueGrey), maxLines: 1),
            Text(subtitle, style: TextStyle(fontSize: 11, color: color), maxLines: 1),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyGraphs(double width) {
    if (_isLoading) return const SizedBox.shrink();
    int crossAxisCount = width < 1100 ? 1 : 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Growth Analytics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: width < 600 ? 1.4 : 1.8,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildGraphCard('Monthly New Users', _monthlyUsers, Colors.green, Icons.person_add),
            _buildGraphCard('Monthly Reservations', _monthlyReservations, Colors.orange, Icons.event),
          ],
        ),
      ],
    );
  }

  Widget _buildGraphCard(String title, List<MonthlyData> data, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(icon, color: color, size: 20), const SizedBox(width: 8), Text(title, style: const TextStyle(fontWeight: FontWeight.bold))]),
          const Expanded(child: SizedBox(height: 20)),
          Expanded(
            flex: 8,
            child: LayoutBuilder(
              builder: (context, constraints) {
                double maxVal = data.isEmpty ? 1.0 : data.map((e) => e.count).reduce((a, b) => a > b ? a : b).toDouble();
                if (maxVal == 0) maxVal = 1.0;

                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: data.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    double barHeight = (data[index].count / maxVal) * (constraints.maxHeight - 40);
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('${data[index].count}', style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Container(
                          width: 20,
                          height: barHeight > 0 ? barHeight : 2,
                          decoration: BoxDecoration(color: color.withOpacity(0.7), borderRadius: BorderRadius.circular(4)),
                        ),
                        const SizedBox(height: 4),
                        Text(_monthLabel(data[index].month), style: const TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _monthLabel(int m) => ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m - 1];

  Widget _buildQuickActions(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _actionContainer(isMobile, 'Verify Landlords', 'Pending approvals', Icons.verified_user, Colors.purple, () => _navigateToPage(const AdminLandlordsPage())),
            _actionContainer(isMobile, 'Manage Users', 'Access controls', Icons.manage_accounts, Colors.blue, () => _navigateToPage(const AdminUsersPage())),
          ],
        ),
      ],
    );
  }

  Widget _actionContainer(bool isMobile, String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return SizedBox(
      width: isMobile ? double.infinity : 320,
      child: ListTile(
        onTap: onTap,
        tileColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color, size: 20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right, size: 16),
      ),
    );
  }
}