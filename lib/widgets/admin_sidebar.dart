import 'package:flutter/material.dart';
import '../admin_pages/admin_home.dart';
import '../admin_pages/admin_properties.dart';
import '../admin_pages/users.dart';
import '../admin_pages/admin_reports.dart';
import '../admin_pages/admin_settings.dart';
import '../admin_pages/admin_landlords.dart'; // Import the verification page
import '../data/session.dart';
import '../logout.dart';

class AdminSidebar extends StatelessWidget {
  const AdminSidebar({super.key});

  void _go(BuildContext context, Widget page) {
    Navigator.pop(context); // Close the drawer
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  void _goReplacement(BuildContext context, Widget page) {
    Navigator.pop(context); // Close the drawer
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Session.currentUser;
    
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFF1565C0)),
            accountName: Text(
              user?.displayName ?? 'Admin',
              style: const TextStyle(color: Colors.white),
            ),
            accountEmail: Text(
              user?.email ?? 'admin@example.com',
              style: const TextStyle(color: Colors.white70),
            ),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.admin_panel_settings, color: Color(0xFF1565C0)),
            ),
          ),

          // Dashboard (Links to AdminHome)
          ListTile(
            leading: const Icon(Icons.dashboard),
            title: const Text('Dashboard'),
            onTap: () => _go(context, const AdminHome()),
          ),

          // Landlord Verification (New Page)
          ListTile(
            leading: const Icon(Icons.verified_user),
            title: const Text('Verify Landlords'),
            onTap: () => _go(context, const AdminLandlordsPage()),
          ),

          // Properties
          ListTile(
            leading: const Icon(Icons.home_work),
            title: const Text('Properties'),
            onTap: () => _go(context, const AdminPropertiesPage()),
          ),

          // Users
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('Users'),
            onTap: () => _go(context, const AdminUsersPage()),
          ),

          // Reports
          ListTile(
            leading: const Icon(Icons.report),
            title: const Text('Reports'),
            onTap: () => _go(context, const AdminReportsPage()),
          ),

          const Divider(),

          // Settings
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            onTap: () => _go(context, const AdminSettings()),
          ),

          // Logout
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            onTap: () => _goReplacement(context, const LogoutPage()),
          ),
        ],
      ),
    );
  }
}

class AdminSidePanel extends StatelessWidget {
  const AdminSidePanel({super.key});

  void _go(BuildContext context, Widget page) {
    // For the persistent side panel, we usually want to replace the body content.
    // However, since your architecture pushes new pages, we will use pushReplacement
    // to avoid building a giant stack of pages when clicking the sidebar repeatedly.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  void _goReplacement(BuildContext context, Widget page) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Session.currentUser;
    return Container(
      width: 260,
      color: Colors.white,
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFF1565C0)),
            accountName: Text(
              user?.displayName ?? 'Admin',
              style: const TextStyle(color: Colors.white),
            ),
            accountEmail: Text(
              user?.email ?? 'admin@example.com',
              style: const TextStyle(color: Colors.white70),
            ),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.admin_panel_settings, color: Color(0xFF1565C0)),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // Dashboard
                ListTile(
                  leading: const Icon(Icons.dashboard),
                  title: const Text('Dashboard'),
                  onTap: () => _go(context, const AdminHome()),
                ),

                // Landlord Verification
                ListTile(
                  leading: const Icon(Icons.verified_user),
                  title: const Text('Verify Landlords'),
                  onTap: () => _go(context, const AdminLandlordsPage()),
                ),

                // Properties
                ListTile(
                  leading: const Icon(Icons.home_work),
                  title: const Text('Properties'),
                  onTap: () => _go(context, const AdminPropertiesPage()),
                ),

                // Users
                ListTile(
                  leading: const Icon(Icons.people),
                  title: const Text('Users'),
                  onTap: () => _go(context, const AdminUsersPage()),
                ),

                // Reports
                ListTile(
                  leading: const Icon(Icons.report),
                  title: const Text('Reports'),
                  onTap: () => _go(context, const AdminReportsPage()),
                ),

                // Settings
                ListTile(
                  leading: const Icon(Icons.settings),
                  title: const Text('Settings'),
                  onTap: () => _go(context, const AdminSettings()),
                ),

                // Logout
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Logout'),
                  onTap: () => _goReplacement(context, const LogoutPage()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}