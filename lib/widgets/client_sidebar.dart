import 'package:flutter/material.dart';
import '../client_pages/client_home.dart';
import '../client_pages/client_properties.dart';
import '../client_pages/client_profile.dart';
import '../client_pages/client_settings.dart';
import '../client_pages/client_messages.dart';
import '../client_pages/client_notifications.dart';
import '../client_pages/client_help.dart';
import '../logout.dart';
import '../data/session.dart';


class ClientSideBar extends StatelessWidget {
  const ClientSideBar({super.key});

  void _go(BuildContext context, Widget page) {
    Navigator.pop(context);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final user = Session.currentUser;
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: Colors.blue),
            accountName: Text(user?.displayName ?? 'Client',
                style: const TextStyle(color: Colors.white)),
            accountEmail: Text(user?.email ?? '',
                style: const TextStyle(color: Colors.white70)),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, color: Colors.blue, size: 36),
            ),
          ),
          _sidebarItem(context, Icons.home, 'Home', const ClientHome()),
          _sidebarItem(context, Icons.business, 'Properties', const ClientProperties()),
          _sidebarItem(context, Icons.message, 'Messages', const ClientMessages()),
          _sidebarItem(context, Icons.notifications, 'Notifications', const ClientNotifications()),
          _sidebarItem(context, Icons.settings, 'Settings', const ClientSettings()),
          _sidebarItem(context, Icons.help_center, 'Help & Support', const ClientHelp()),
          const Divider(),
          _sidebarItem(context, Icons.person, 'Profile', const ClientProfile()),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => const LogoutPage()));
            },
          ),
        ],
      ),
    );
  }

  ListTile _sidebarItem(
      BuildContext context, IconData icon, String title, Widget page) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () => _go(context, page),
    );
  }
}

class ClientSidePanel extends StatefulWidget {
  const ClientSidePanel({super.key});

  @override
  State<ClientSidePanel> createState() => _ClientSidePanelState();
}

class _ClientSidePanelState extends State<ClientSidePanel>
    with SingleTickerProviderStateMixin {
  bool _isHidden = false; 

  void _toggleVisibility() {
    setState(() {
      _isHidden = !_isHidden;
    });
  }

  void _go(BuildContext context, Widget page) {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
  }

 @override
Widget build(BuildContext context) {
  final user = Session.currentUser;

  return Stack(
    children: [
      AnimatedPositioned(
        duration: const Duration(milliseconds: 300),
        left: _isHidden ? -250 : 0,
        top: 0,
        bottom: 0,
        child: Material(
          elevation: 4,
          child: Container(
            width: 250,
            color: Colors.blue.shade50,
            child: Column(
              children: [
                Container(
                  color: Colors.blue,
                  padding:
                      const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      const CircleAvatar(
                        backgroundColor: Colors.white,
                        radius: 20,
                        child: Icon(Icons.person, color: Colors.blue, size: 24),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user?.displayName ?? 'Client',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold)),
                            Text(user?.email ?? '',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: ListView(
                    children: [
                      _menuItem(Icons.home, 'Home', const ClientHome()),
                      _menuItem(Icons.business, 'Properties', const ClientProperties()),
                      _menuItem(Icons.message, 'Messages', const ClientMessages()),
                      _menuItem(Icons.notifications, 'Notifications', const ClientNotifications()),
                      _menuItem(Icons.settings, 'Settings', const ClientSettings()),
                      _menuItem(Icons.help, 'Help', const ClientHelp()),
                      const Divider(),
                      _menuItem(Icons.person, 'Profile', const ClientProfile()),
                      _menuItem(Icons.logout, 'Logout', const LogoutPage(), logout: true),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      Positioned(
        top: MediaQuery.of(context).size.height / 2 - 20, 
        left: _isHidden ? 0 : 250, 
        child: GestureDetector(
          onTap: _toggleVisibility,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Colors.black26, blurRadius: 4)
              ],
            ),
            child: Icon(
              _isHidden ? Icons.arrow_right : Icons.arrow_left,
              color: Colors.white,
              size: 22,
            ),
          ),
        ),
      ),
    ],
  );
}




  Widget _menuItem(IconData icon, String title, Widget page,
      {bool logout = false}) {
    return InkWell(
      onTap: () {
        if (logout) {
          Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (_) => page));
        } else {
          _go(context, page);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12),
        child: Row(
          children: [
            Icon(icon, color: Colors.blue),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }
}
