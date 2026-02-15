import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'profilecreation_page.dart'; // Assuming this import is correct

class VerifyEmailPage extends StatefulWidget {
  final String email;
  final String role;
  final String password;

  const VerifyEmailPage({
    super.key,
    required this.email,
    required this.role,
    required this.password,
  });

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  bool _loading = false;
  bool _emailSent = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sendVerificationEmail();
    _startAutoCheck();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Sends the verification email using the .then().catchError() pattern.
  Future<void> _sendVerificationEmail() async {
    setState(() {
      _loading = true;
    });

    try {
      User? user = FirebaseAuth.instance.currentUser;

      // --- User Creation/Sign-in Logic (Must precede the send email call) ---
      if (user == null) {
        try {
          // 1. Attempt to create user
          UserCredential userCred = await FirebaseAuth.instance
              .createUserWithEmailAndPassword(
            email: widget.email,
            password: widget.password,
          );
          user = userCred.user;
        } on FirebaseAuthException catch (e) {
          if (e.code == 'email-already-in-use') {
            // 2. If already created, sign them in to get the user object
            UserCredential userCred =
                await FirebaseAuth.instance.signInWithEmailAndPassword(
              email: widget.email,
              password: widget.password,
            );
            user = userCred.user;
          } else {
            // Re-throw other sign-up errors to be caught by the outer catch block
            rethrow;
          }
        }
      }
      // ------------------------------------------------------------------------

      if (user != null && !user.emailVerified) {
        // --- Applying the requested .then().catchError() pattern ---
        await user.sendEmailVerification().then((_) {
          // Success logic
          setState(() {
            _emailSent = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Verification email sent.")),
          );
          // FIX: Use 'user!.email' to satisfy null safety rules within the async callback
          print("Verification email sent to ${user!.email}");
        }).catchError((error) {
          // Error logic
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to send verification email: $error")),
          );
          print("Error sending verification email: $error");
        });
        // ----------------------------------------------------------
      }
    } on FirebaseAuthException catch (e) {
      // Catch errors related to sign-up/sign-in outside the sendEmailVerification call
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Authentication Error: ${e.message}")),
      );
      print("Authentication Error: ${e.message}");
    } catch (e) {
      // Catch any other unexpected errors
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Unexpected error: $e")),
      );
      print("Unexpected error: $e");
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  /// Start auto-checking every 3 seconds if user verified
  void _startAutoCheck() {
    _timer = Timer.periodic(const Duration(seconds: 3), (_) async {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Must reload the user to get the latest emailVerified status
        await user.reload(); 
        user = FirebaseAuth.instance.currentUser; // Get the reloaded user object

        if (user!.emailVerified) {
          _timer?.cancel();
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => ProfileCreationPage(
                email: widget.email,
                role: widget.role,
              ),
            ),
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Verify Email")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: _loading
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _emailSent
                          ? "A verification email has been sent to:\n**${widget.email}**\n\n"
                              "Open your mail app and click the link to verify."
                          : "Please wait while we prepare to send the verification email...",
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 30),
                    TextButton.icon(
                      onPressed: _sendVerificationEmail,
                      icon: const Icon(Icons.refresh),
                      label: const Text("Resend Link"),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      "Once you click the link in your email, this page will automatically proceed to the next step.",
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}