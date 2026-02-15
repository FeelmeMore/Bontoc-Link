import 'package:bondoc_link_house_and_venue/repository/LoginRepository.dart';
import 'package:bondoc_link_house_and_venue/repository/UserRepository.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'client_pages/client_home.dart';
import 'forgot_password.dart';
import 'landlord_pages/landlord_home.dart';
import 'admin_pages/admin_home.dart';
import 'signup.dart';
import 'data/session.dart';
import 'data/AppUser.dart';
import 'client_pages/client_properties.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  final LoginRepositoryImpl loginRepo = LoginRepositoryImpl();
  final UserRepositoryImpl userRepo = UserRepositoryImpl();
  final FirebaseAuth auth = FirebaseAuth.instance;

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not launch $urlString')),
        );
      }
    }
  }

  void _login() async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // Attempt login
      final loginUser = await loginRepo.loginUser(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      if (loginUser == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text("Login failed. User not found or invalid credentials."),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
        return;
      }

      // Extract role and approval status
      final role = loginUser['Role'] ?? 'client';
      final approvalStatus = loginUser['approvalStatus'] ?? 'approved';

      // Handle pending landlord
      if (role == 'landlord' && approvalStatus == 'pending') {
        await auth.signOut();
        if (!mounted) return;

        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const PendingApprovalPage(),
          ),
        );
        return;
      }

      // Build AppUser
      final appUser = AppUser(
        id: loginUser['uid'] ?? '',
        email: loginUser['Email'] ?? '',
        role: role,
        displayName:
            "${loginUser['FirstName'] ?? ''}${loginUser['MiddleInitial'] != null && loginUser['MiddleInitial'] != '' ? ' ${loginUser['MiddleInitial']}. ' : ' '}${loginUser['LastName'] ?? ''}${loginUser['NameExtension'] != null && loginUser['NameExtension'] != '' ? ', ${loginUser['NameExtension']}' : ''}",
        mobile: loginUser['Mobile'] ?? '',
        address: loginUser['Address'] ?? '',
        age: loginUser['Age'] ?? '',
        gender: loginUser['Gender'] ?? '',
      );

      await Session.setUser(appUser);

      // Update lastSeen timestamp in Firestore
      await userRepo.updateLastSeen(appUser.id);

      Widget targetPage;
      switch (role) {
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

      if (!mounted) return;

      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => targetPage),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String errorMessage = "Login failed. Please try again.";
      switch (e.code) {
        case 'user-not-found':
          errorMessage = "No user found with this email address.";
          break;
        case 'wrong-password':
          errorMessage = "Incorrect password. Please try again.";
          break;
        case 'invalid-email':
          errorMessage = "Invalid email format.";
          break;
        case 'user-disabled':
          errorMessage = "This account has been disabled.";
          break;
        case 'too-many-requests':
          errorMessage = "Too many failed attempts. Please try again later.";
          break;
        case 'network-request-failed':
          errorMessage = "Network error. Please check your connection.";
          break;
        case 'invalid-credential':
        case 'INVALID_LOGIN_CREDENTIALS':
          errorMessage =
              "Invalid credentials. Please check your email and password.";
          break;
        case 'operation-not-allowed':
          errorMessage = "Email/password accounts are not enabled.";
          break;
        default:
          errorMessage = "Authentication failed: ${e.message}";
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(errorMessage)),
            ],
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Dismiss',
            textColor: Colors.white,
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
            },
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("An unexpected error occurred: $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _forgotPassword() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPasswordPage()),
    );
  }

  void _continueAsGuest() async {
    final guestUser = AppUser(
      id: '',
      email: '',
      role: 'guest',
      displayName: 'Guest User',
      mobile: '',
      address: '',
      age: '',
      gender: '',
    );

    await Session.setUser(guestUser);

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const ClientProperties(isGuest: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 1. Get screen dimensions
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 600;
    
    // 2. Calculate a text scaling factor
    // On phones (width < 600), scale is 1.0. On tablets/web, it grows.
    final double textScale = isSmallScreen ? 1.0 : 1.3;

    return Scaffold(
      body: Container(
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isSmallScreen ? 16.0 : 32.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Card(
                elevation: 12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: EdgeInsets.all(isSmallScreen ? 24.0 : 40.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          "assets/icon/logo.jpeg",
                          height: isSmallScreen ? 90 : 120, // Responsive Logo
                        ),
                        const SizedBox(height: 16),
                        
                        // --- RESPONSIVE HEADER TEXT ---
                        Text(
                          "Login to Bontoc Link:\nHouse and Venue Finder",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22 * textScale, // Scales up on tablets
                            fontWeight: FontWeight.w800, // Extra bold
                            color: Colors.blue[800],
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 30),
                        
                        TextFormField(
                          controller: _emailController,
                          style: TextStyle(fontSize: 16 * textScale),
                          decoration: InputDecoration(
                            labelText: "Email",
                            labelStyle: TextStyle(fontSize: 16 * textScale),
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.email_outlined),
                            contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                          ),
                          validator: (val) => val == null || val.isEmpty ? "Enter your email" : null,
                        ),
                        const SizedBox(height: 20),
                        
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: TextStyle(fontSize: 16 * textScale),
                          decoration: InputDecoration(
                            labelText: "Password",
                            labelStyle: TextStyle(fontSize: 16 * textScale),
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.lock_outline),
                            contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                          validator: (val) => val == null || val.isEmpty ? "Enter your password" : null,
                        ),
                        const SizedBox(height: 16),
                        
                        // --- GUEST BUTTON ---
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _continueAsGuest,
                            icon: Icon(Icons.person_outline, size: 24 * textScale),
                            label: Text(
                              'Continue as Guest',
                              style: TextStyle(
                                fontSize: 16 * textScale,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        
                        // --- RESPONSIVE LOGIN BUTTON ---
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              elevation: 5,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: _isLoading
                                ? const CircularProgressIndicator(color: Colors.white)
                                : Text(
                                    "LOGIN",
                                    style: TextStyle(
                                      fontSize: 18 * textScale,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.2,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                        
                        const SizedBox(height: 12),
                        
                        TextButton(
                          onPressed: _forgotPassword,
                          child: Text(
                            "Forgot Password?",
                            style: TextStyle(
                              fontSize: 16 * textScale,
                              color: Colors.grey[700],
                            ),
                          ),
                        ),
                        
                        const Divider(height: 30),
                        
                        // Social Icons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _socialButton("assets/icon/Google.png", "https://accounts.google.com/signin", isSmallScreen),
                            const SizedBox(width: 24),
                            _socialButton("assets/icon/Facebook.png", "https://www.facebook.com/login/", isSmallScreen),
                          ],
                        ),
                        
                        const SizedBox(height: 20),

                        // --- RESPONSIVE SIGN UP TEXT ---
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              "Don't have an account? ",
                              style: TextStyle(fontSize: 16 * textScale),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(builder: (_) => const SignUpPage()),
                                );
                              },
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                "Sign up",
                                style: TextStyle(
                                  fontSize: 18 * textScale,
                                  fontWeight: FontWeight.w900,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Update social button to take boolean flag for size
  Widget _socialButton(String assetPath, String url, bool isSmallScreen) {
    return InkWell(
      onTap: () => _launchUrl(url),
      borderRadius: BorderRadius.circular(50),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.grey.shade100,
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Image.asset(
          assetPath, 
          height: isSmallScreen ? 32 : 40, 
          width: isSmallScreen ? 32 : 40 
        ),
      ),
    );
  }
}

/// ─── RESPONSIVE PENDING LANDLORD SCREEN ─────────────────────────────
class PendingApprovalPage extends StatelessWidget {
  const PendingApprovalPage({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 400;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Pending Approval'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.hourglass_empty,
                  size: isSmallScreen ? 60 : 80,
                  color: Colors.orange,
                ),
                const SizedBox(height: 24),
                Text(
                  'Your Landlord account is under admin review.\nPlease wait for approval before logging in.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 16 : 18,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    label: const Text('Return to Login', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                         borderRadius: BorderRadius.circular(10)
                      )
                    ),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}