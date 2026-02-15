import 'package:flutter/material.dart';
import '../widgets/landlord_sidebar.dart';
import '../data/session.dart';
import '../repository/PropertiesRepository.dart';
import '../repository/ReservationRepository.dart';
import '../landlord_pages/landlord_property_listing.dart';
import '../landlord_pages/landlord_add_property.dart';
import '../landlord_pages/landlord_reservations.dart';
import '../landlord_pages/landlord_messages.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';

class LandlordHome extends StatefulWidget {
  const LandlordHome({super.key});

  @override
  State<LandlordHome> createState() => _LandlordHomeState();
}

class _LandlordHomeState extends State<LandlordHome> {
  final PropertiesRepositoryImpl _propertiesRepository =
      PropertiesRepositoryImpl();
  final ReservationRepositoryImpl _reservationRepository =
      ReservationRepositoryImpl();

  StreamSubscription? _propertiesSubscription;

  int _totalProperties = 0;
  int _approvedProperties = 0;
  Map<String, int> _reservationStats = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  @override
  void dispose() {
    _propertiesSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
    final user = Session.currentUser;
    if (user != null) {
      setState(() => _isLoading = true);

      try {
        _propertiesSubscription =
            _propertiesRepository.getPropertiesByUser(user.id).listen(
          (properties) {
            setState(() {
              _totalProperties = properties.length;
              _approvedProperties =
                  properties.where((p) => p.isApproved).length;
            });
          },
          onError: (error) {
            if (mounted) {
              setState(() {
                _totalProperties = 0;
                _approvedProperties = 0;
              });
            }
            if (kDebugMode) print('Error fetching properties: $error');
          },
        );

        final reservationStats =
            await _reservationRepository.getReservationStats(
          user.id,
          isLandlord: true,
        );

        if (mounted) {
          setState(() {
            _reservationStats = reservationStats;
            _isLoading = false;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        if (kDebugMode) print('Error loading dashboard: $e');
      }
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _navigateToPage(Widget page) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    // Updated breakpoint logic matching ClientHome
    bool isLargeScreen = screenWidth > 900;
    final user = Session.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      // 1. Add Drawer for small screens
      drawer: !isLargeScreen ? const Drawer(child: LandlordSidePanel()) : null,
      // 2. Add AppBar for small screens
      appBar: !isLargeScreen
          ? AppBar(
              backgroundColor: const Color(0xFF1565C0),
              title: const Text('Landlord Dashboard',
                  style: TextStyle(color: Colors.white)),
              iconTheme: const IconThemeData(color: Colors.white),
            )
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 3. Show persistent sidebar only on large screens
          if (isLargeScreen)
            const SizedBox(width: 260, child: LandlordSidePanel()),
          
          // 4. Content Area
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcomeHeader(user),
                  const SizedBox(height: 32),
                  _buildQuickActions(screenWidth), // Passed screenWidth for responsiveness
                  const SizedBox(height: 32),
                  _buildStatsCards(screenWidth),   // Passed screenWidth for responsiveness
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeHeader(user) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1565C0),
            Color(0xFF1976D2),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1565C0).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
              border:
                  Border.all(color: Colors.white.withOpacity(0.3), width: 2),
            ),
            child: const Icon(
              Icons.business,
              size: 40,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Landlord Dashboard',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Welcome, ${user?.displayName ?? 'Landlord'}!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage your properties and reservations',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          // Hide big icon on very small screens to prevent overflow
          if (MediaQuery.of(context).size.width > 600)
            Icon(
              Icons.apartment,
              size: 60,
              color: Colors.white.withOpacity(0.3),
            ),
        ],
      ),
    );
  }

  // Updated to handle mobile wrapping better
  Widget _buildQuickActions(double screenWidth) {
    bool isMobile = screenWidth < 800;

    // Defines the cards
    final card1 = _buildActionCard(
      title: 'Add Property',
      subtitle: 'List a new property',
      icon: Icons.add_home,
      color: Colors.green,
      onTap: () => _navigateToPage(const LandlordAddProperty()),
    );
    final card2 = _buildActionCard(
      title: 'Manage Properties',
      subtitle: 'View your listings',
      icon: Icons.home_work,
      color: Colors.blue,
      onTap: () => _navigateToPage(const LandlordPropertyListing()),
    );
    final card3 = _buildActionCard(
      title: 'Reservations',
      subtitle: 'Manage bookings',
      icon: Icons.calendar_month,
      color: Colors.orange,
      onTap: () => _navigateToPage(const LandlordReservations()),
    );
    final card4 = _buildActionCard(
      title: 'Messages',
      subtitle: 'Chat with clients',
      icon: Icons.message,
      color: Colors.purple,
      onTap: () => _navigateToPage(const LandlordMessages()),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1565C0),
          ),
        ),
        const SizedBox(height: 16),
        // If mobile, use Column to stack vertically, otherwise use Row
        if (isMobile) ...[
          SizedBox(width: double.infinity, child: card1),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: card2),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: card3),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: card4),
        ] else ...[
          Row(
            children: [
              Expanded(child: card1),
              const SizedBox(width: 16),
              Expanded(child: card2),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: card3),
              const SizedBox(width: 16),
              Expanded(child: card4),
            ],
          ),
        ]
      ],
    );
  }

  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Updated to handle mobile wrapping better
  Widget _buildStatsCards(double screenWidth) {
    bool isMobile = screenWidth < 800;

    final stat1 = _buildStatCard(
      title: 'Total Properties',
      value: '$_totalProperties',
      icon: Icons.home,
      color: Colors.blue,
      subtitle: '$_approvedProperties approved',
    );

    final stat2 = _buildStatCard(
      title: 'Reservations',
      value: '${_reservationStats['total'] ?? 0}',
      icon: Icons.calendar_today,
      color: Colors.green,
      subtitle: '${_reservationStats['pending'] ?? 0} pending',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Your Portfolio',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1565C0),
          ),
        ),
        const SizedBox(height: 16),
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else if (isMobile) ...[
             SizedBox(width: double.infinity, child: stat1),
             const SizedBox(height: 16),
             SizedBox(width: double.infinity, child: stat2),
        ] else
          Row(
            children: [
              Expanded(child: stat1),
              const SizedBox(width: 16),
              Expanded(child: stat2),
            ],
          ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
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
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}