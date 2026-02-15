import 'package:flutter/material.dart';
import '../landlord_pages/landlord_home.dart';
import '../landlord_pages/landlord_property_listing.dart';
import '../landlord_pages/landlord_reservations.dart';
import '../landlord_pages/landlord_profile.dart';
import '../landlord_pages/landlord_settings.dart';
import '../landlord_pages/landlord_messages.dart';
import '../landlord_pages/landlord_notifications.dart';
import '../landlord_pages/landlord_help.dart';
import '../logout.dart';
import '../data/session.dart';

// 1. MOBILE DRAWER
class LandlordSideBar extends StatelessWidget {
  // Add this parameter to know which page is active
  final String currentRoute;
  
  const LandlordSideBar({super.key, this.currentRoute = ''});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: _LandlordMenuContent(isMobile: true, currentRoute: currentRoute),
    );
  }
}

// 2. DESKTOP PANEL
class LandlordSidePanel extends StatelessWidget {
  // Add this parameter here too
  final String currentRoute;

  const LandlordSidePanel({super.key, this.currentRoute = ''});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      color: Colors.white,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: Colors.black12)),
        ),
        child: _LandlordMenuContent(isMobile: false, currentRoute: currentRoute),
      ),
    );
  }
}

// 3. SHARED MENU CONTENT
class _LandlordMenuContent extends StatelessWidget {
  final bool isMobile;
  final String currentRoute; // We use this to check which item to highlight

  const _LandlordMenuContent({
    required this.isMobile, 
    required this.currentRoute
  });

  void _navigate(BuildContext context, Widget page) {
    if (isMobile) {
      Navigator.pop(context); 
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Session.currentUser;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        UserAccountsDrawerHeader(
          decoration: const BoxDecoration(color: Color(0xFF1565C0)),
          accountName: Text(
            user?.displayName ?? 'Landlord',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          accountEmail: Text(user?.email ?? ''),
          currentAccountPicture: const CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(Icons.person, color: Color(0xFF1565C0), size: 40),
          ),
        ),

        // --- MENU ITEMS with Selection Logic ---
        
        _buildMenuItem(context, 'Dashboard', Icons.dashboard, const LandlordHome(), 
            isSelected: currentRoute == 'home'),
            
        _buildMenuItem(context, 'My Properties', Icons.home_work, const LandlordPropertyListing(),
            isSelected: currentRoute == 'properties'),
            
        _buildMenuItem(context, 'Reservations', Icons.calendar_month, const LandlordReservations(),
            isSelected: currentRoute == 'reservations'),
            
        _buildMenuItem(context, 'Messages', Icons.message, const LandlordMessages(),
            isSelected: currentRoute == 'messages'),
            
        _buildMenuItem(context, 'Notifications', Icons.notifications, const LandlordNotifications(),
            isSelected: currentRoute == 'notifications'),
            
        _buildMenuItem(context, 'Settings', Icons.settings, const LandlordSettings(),
            isSelected: currentRoute == 'settings'),
            
        _buildMenuItem(context, 'Help', Icons.help, const LandlordHelp(),
            isSelected: currentRoute == 'help'),
        
        const Divider(),
        
        _buildMenuItem(context, 'Profile', Icons.person, const LandlordProfile(),
            isSelected: currentRoute == 'profile'),
            
        const Divider(),
        
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: const Text('Logout', style: TextStyle(color: Colors.red)),
          onTap: () {
            if (isMobile) Navigator.pop(context);
            Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const LogoutPage()));
          },
        ),
      ],
    );
  }

  Widget _buildMenuItem(BuildContext context, String title, IconData icon, Widget page, {bool isSelected = false}) {
    // If selected, use blue color. If not, use grey/black.
    final color = isSelected ? const Color(0xFF1565C0) : Colors.grey[700];
    final textColor = isSelected ? const Color(0xFF1565C0) : Colors.black87;
    final bgColor = isSelected ? const Color(0xFFE3F2FD) : null; // Light blue background if selected

    return Container(
      color: bgColor, // Apply background color
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(
          title, 
          style: TextStyle(color: textColor, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)
        ),
        onTap: () => _navigate(context, page),
      ),
    );
  }
}