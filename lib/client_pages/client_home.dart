import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import '../widgets/client_sidebar.dart';
import '../data/session.dart';
import '../repository/BookmarkRepository.dart';
import '../repository/ReservationRepository.dart';
import '../client_pages/client_properties.dart';
import '../client_pages/client_bookmark.dart';
import '../client_pages/client_reservations.dart';
import '../data/Bookmark.dart';
import '../data/Reservation.dart';

class RecentPropertiesManager {
  static final RecentPropertiesManager _instance =
      RecentPropertiesManager._internal();
  factory RecentPropertiesManager() => _instance;
  RecentPropertiesManager._internal();

  final List<Map<String, String>> _recentProperties = [];

  List<Map<String, String>> get recentProperties =>
      List.unmodifiable(_recentProperties);

  void addProperty(Map<String, String> property) {
    _recentProperties.removeWhere((p) => p['id'] == property['id']);
    _recentProperties.insert(0, property);
    if (_recentProperties.length > 10) _recentProperties.removeLast();
  }
}

class ClientHome extends StatefulWidget {
  final bool isGuest;
  const ClientHome({super.key, this.isGuest = false});

  @override
  State<ClientHome> createState() => _ClientHomeState();
}

class _ClientHomeState extends State<ClientHome> {
  final BookmarkRepositoryImpl _bookmarkRepository = BookmarkRepositoryImpl();
  final ReservationRepositoryImpl _reservationRepository =
      ReservationRepositoryImpl();

  StreamSubscription<List<Bookmark>>? _bookmarkSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _notificationSubscription;
  StreamSubscription<List<Reservation>>? _reservationSubscription; // Added live subscription

  int _bookmarkCount = 0;
  Map<String, int> _reservationStats = {'total': 0};
  bool _isLoading = true;

  List<Map<String, String>> _recentProperties = [];
  List<Map<String, dynamic>> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _loadRecentProperties();
    _initNotifications();
  }

  @override
  void dispose() {
    _bookmarkSubscription?.cancel();
    _notificationSubscription?.cancel();
    _reservationSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
    if (widget.isGuest) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final user = Session.currentUser;
    if (user != null) {
      try {
        // 1. Live Bookmarks Count
        _bookmarkSubscription?.cancel();
        _bookmarkSubscription = _bookmarkRepository
            .getUserBookmarksStream(user.id)
            .listen((bookmarks) {
          if (mounted) {
            setState(() {
              _bookmarkCount = bookmarks.length;
            });
          }
        }, onError: (e) => debugPrint('Bookmark Stream Error: $e'));

        // 2. Live Reservations Count (Fixes the 0 display issue)
        _reservationSubscription?.cancel();
        _reservationSubscription = _reservationRepository
            .getClientReservations(user.id)
            .listen((reservations) {
          if (mounted) {
            setState(() {
              _reservationStats = {
                // total counts every reservation regardless of status
                'total': reservations.length, 
                'pending': reservations.where((r) => r.status.toLowerCase() == 'pending').length,
                'approved': reservations.where((r) => r.status.toLowerCase() == 'approved').length,
              };
              _isLoading = false;
            });
          }
        }, onError: (e) => debugPrint('Reservation Stream Error: $e'));

      } catch (e) {
        if (mounted) setState(() => _isLoading = false);
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _loadRecentProperties() {
    setState(() {
      _recentProperties = RecentPropertiesManager().recentProperties;
    });
  }

  void _initNotifications() {
    if (widget.isGuest) return;
    final userId = Session.currentUser?.id;
    if (userId == null) return;

    _notificationSubscription =
        _reservationRepository.getUserNotifications(userId).listen((data) {
      if (mounted) setState(() => _notifications = data);
    }, onError: (e) => debugPrint('Notification Error: $e'));
  }

  void _navigateToPage(Widget page) {
    if (widget.isGuest) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  void _showNotificationsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notifications'),
        content: SizedBox(
          width: 400,
          child: _notifications.isEmpty
              ? const Text('No notifications')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: _notifications.length,
                  itemBuilder: (context, index) {
                    final notif = _notifications[index];
                    return ListTile(
                      title: Text(notif['title'] ?? ''),
                      subtitle: Text(notif['body'] ?? ''),
                      trailing: notif['read'] == true
                          ? null
                          : const Icon(Icons.circle, size: 10, color: Colors.red),
                      onTap: () async {
                        if (notif['id'] != null) {
                          await _reservationRepository.markNotificationAsRead(notif['id']);
                        }
                      },
                    );
                  },
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isLargeScreen = screenWidth > 900;
    final user = Session.currentUser;

    return Scaffold(
      drawer: !isLargeScreen ? const Drawer(child: ClientSidePanel()) : null,
      appBar: !isLargeScreen 
          ? AppBar(
              backgroundColor: const Color(0xFF1565C0),
              title: const Text('Dashboard', style: TextStyle(color: Colors.white)),
              iconTheme: const IconThemeData(color: Colors.white),
            ) 
          : null,
      body: Row(
        children: [
          if (isLargeScreen) 
            const SizedBox(width: 260, child: ClientSidePanel()),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/icon/maligcong01-1.jpg',
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned.fill(child: Container(color: Colors.black.withOpacity(0.2))),
                SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildWelcomeHeader(user),
                        const SizedBox(height: 32),
                        _buildStatsCards(),
                        const SizedBox(height: 32),
                        _buildRecentlyVisited(),
                      ],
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

  Widget _buildWelcomeHeader(user) {
    bool hasUnread = _notifications.any((n) => n['read'] == false);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF1976D2)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 35,
            backgroundColor: Colors.white24,
            child: Icon(Icons.person, size: 35, color: Colors.white),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Welcome back!', style: TextStyle(color: Colors.white70, fontSize: 16)),
                Text(
                  widget.isGuest ? 'Guest' : (user?.displayName ?? 'Client'),
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Badge(
              isLabelVisible: hasUnread,
              child: const Icon(Icons.notifications, color: Colors.white, size: 28),
            ),
            onPressed: _showNotificationsDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCards() {
    if (widget.isGuest) return const SizedBox.shrink();
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: Colors.white));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Your Activity', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _HoverStatCard(
              title: 'Bookmarks',
              value: '$_bookmarkCount',
              icon: Icons.bookmark,
              color: const Color(0xFFFFFDD0),
              onTap: () => _navigateToPage(const ClientBookmark()),
            ),
            _HoverStatCard(
              title: 'Reservations',
              value: '${_reservationStats['total']}',
              icon: Icons.calendar_today,
              color: const Color(0xFFFFFDD0),
              onTap: () => _navigateToPage(const ClientReservations()),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentlyVisited() {
    if (_recentProperties.isEmpty) {
      return const Text('No recently visited properties.', style: TextStyle(color: Colors.white70));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Recently Visited', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: _recentProperties.map((p) => _PropertyCard(
            title: p['title'] ?? 'No Name',
            location: p['location'] ?? '',
            imageUrl: p['imageUrl'] ?? '',
            onTap: () => _navigateToPage(const ClientProperties()),
          )).toList(),
        ),
      ],
    );
  }
}

class _HoverStatCard extends StatefulWidget {
  final String title, value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _HoverStatCard({required this.title, required this.value, required this.icon, required this.color, required this.onTap});

  @override
  State<_HoverStatCard> createState() => _HoverStatCardState();
}

class _HoverStatCardState extends State<_HoverStatCard> {
  bool _isHovered = false;
  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 800;
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: isMobile ? MediaQuery.of(context).size.width - 48 : 250,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: _isHovered ? 12 : 6)],
        ),
        child: InkWell(
          onTap: widget.onTap,
          child: Row(
            children: [
              Icon(widget.icon, size: 30, color: const Color(0xFF1565C0)),
              const SizedBox(width: 15),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title, style: const TextStyle(fontSize: 14, color: Colors.black87)),
                  Text(widget.value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
                ],
              ),
              const Spacer(),
              const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.black45),
            ],
          ),
        ),
      ),
    );
  }
}

class _PropertyCard extends StatelessWidget {
  final String title, location, imageUrl;
  final VoidCallback onTap;
  const _PropertyCard({required this.title, required this.location, required this.imageUrl, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 250,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: Image.network(imageUrl, height: 140, width: double.infinity, fit: BoxFit.cover, 
                errorBuilder: (_, __, ___) => Container(height: 140, color: Colors.grey[300], child: const Icon(Icons.broken_image))),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(location, style: const TextStyle(fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}