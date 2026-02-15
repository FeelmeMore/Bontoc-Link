// lib/welcome_page.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../data/session.dart';
import '../data/AppUser.dart';
import 'client_pages/client_home.dart';
import 'landlord_pages/landlord_home.dart';
import 'admin_pages/admin_home.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  bool _isCheckingAuth = true;

  @override
  void initState() {
    super.initState();
    _checkAuthentication();
  }

  Future<void> _checkAuthentication() async {
    try {
      final firebaseUser = FirebaseAuth.instance.currentUser;

      if (firebaseUser != null && firebaseUser.email != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('Users')
            .where('Email', isEqualTo: firebaseUser.email)
            .get();

        if (userDoc.docs.isNotEmpty) {
          final userData = userDoc.docs.first.data();

          final appUser = AppUser(
            id: firebaseUser.uid,
            email: userData['Email'] ?? '',
            role: userData['Role'] ?? 'client',
            displayName:
                "${userData['FirstName'] ?? ''} ${userData['MiddleInitial']?.isNotEmpty == true ? '${userData['MiddleInitial']}. ' : ''}${userData['LastName'] ?? ''}${userData['NameExtension']?.isNotEmpty == true ? ', ${userData['NameExtension']}' : ''}",
            mobile: userData['Mobile'] ?? '',
            address: userData['Address'] ?? '',
            age: userData['Age'] ?? '',
            gender: userData['Gender'] ?? '',
          );

          await Session.setUser(appUser);
          _navigateToHome(appUser.role);
          return;
        }
      }
    } catch (e) {
      print('Error checking authentication: $e');
    }

    if (mounted) {
      setState(() {
        _isCheckingAuth = false;
      });
    }
  }

  void _navigateToHome(String role) {
    Widget targetPage;
    switch (role.toLowerCase()) {
      case 'client':
        targetPage = const ClientHome();
        break;
      case 'landlord':
        targetPage = const LandlordHome();
        break;
      case 'admin':
        targetPage = const AdminHome();
        break;
      default:
        targetPage = const ClientHome();
    }

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => targetPage),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAuth) {
      return Scaffold(
        body: Stack(
          children: [
            SizedBox.expand(
              child: Image.network(
                'https://upload.wikimedia.org/wikipedia/commons/7/74/Bontoc_Poblacion_top_view_from_Maligcong_Road_%28Bontoc%2C_Mountain_Province%3B_12-02-2022%29.jpg',
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                      child: CircularProgressIndicator(color: Colors.white));
                },
                errorBuilder: (_, __, ___) =>
                    Container(color: Colors.blue.shade700),
              ),
            ),
            Container(color: Colors.black.withOpacity(0.35)),
            const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 16),
                  Text(
                    'Checking authentication...',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          SizedBox.expand(
            child: Image.network(
              'https://upload.wikimedia.org/wikipedia/commons/7/74/Bontoc_Poblacion_top_view_from_Maligcong_Road_%28Bontoc%2C_Mountain_Province%3B_12-02-2022%29.jpg',
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(
                    child: CircularProgressIndicator(color: Colors.white));
              },
              errorBuilder: (_, __, ___) => Container(color: Colors.blue.shade700),
            ),
          ),
          Container(color: Colors.black.withOpacity(0.35)),
          Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                double logoSize = constraints.maxWidth * 0.15;
                if (logoSize > 150) logoSize = 150;

                double buttonWidth = constraints.maxWidth * 0.3;
                if (buttonWidth > 250) buttonWidth = 250;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/icon/logo.jpeg',
                      width: logoSize,
                      height: logoSize,
                      errorBuilder: (_,__,___) =>
                          Icon(Icons.home, size: logoSize, color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: constraints.maxWidth * 0.7,
                      child: const Text(
                        'Welcome to Bontoc Link: House and Venue Finder',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                      SizedBox(
                      width: constraints.maxWidth * 0.7,
                      child: const Text(
                        'Your trusted platform for finding comfortable rental houses, Hotels, and event venues around Bontoc. Explore available listings, view locations, and connect directly with property owners all designed to make your search simple, reliable, and convenient.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    SizedBox(
                      width: buttonWidth,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pushNamed(context, '/login'),
                        child: const Text('Login'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: buttonWidth,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white),
                        ),
                        onPressed: () => Navigator.pushNamed(context, '/signup'),
                        child: const Text('Sign Up'),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
