import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../admin_pages/PDFViewerPage.dart'; // Reuse the PDF viewer

class LandlordDashboardPage extends StatelessWidget {
  final String landlordUid; // Pass the UID of the logged-in landlord
  const LandlordDashboardPage({super.key, required this.landlordUid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Landlord Dashboard")),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(landlordUid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data() as Map<String, dynamic>?;

          if (data == null) {
            return const Center(child: Text("No data found"));
          }

          final status = data['status'] ?? 'pending';
          final fileUrl = data['permitOrTinUrl'];

          final first = data['firstName'] ?? '';
          final mi = data['middleInitial'] ?? '';
          final last = data['lastName'] ?? '';
          final ext = data['nameExtension'] ?? '';
          final fullName = "$first $mi $last $ext".replaceAll(RegExp(r'\s+'), ' ').trim();

          final sitio = (data['sitio'] ?? '').toString().trim();
          final barangay = data['barangay'] ?? '';
          final municipality = data['municipality'] ?? '';
          final province = data['province'] ?? '';

          // Handle pending/rejected view
          if (status == 'pending') {
            return _statusMessage(
              icon: Icons.hourglass_empty,
              color: Colors.orange,
              message: "Your account is pending approval.",
            );
          } else if (status == 'rejected') {
            return _statusMessage(
              icon: Icons.cancel,
              color: Colors.red,
              message: "Your account has been rejected. Please contact support.",
            );
          }

          // Approved view
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text("Email: ${data['email']}"),
                Text("Mobile: ${data['mobile'] ?? 'N/A'}"),
                Text(
                  "Address: ${sitio.isNotEmpty ? '$sitio, ' : ''}$barangay, $municipality, $province",
                ),
                Text("Gender: ${data['gender'] ?? 'N/A'}"),
                Text("Age: ${data['age'] ?? 'N/A'}"),
                const SizedBox(height: 16),

                // Document section
                Text(
                  "Business Permit / TIN",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue[700]),
                ),
                const SizedBox(height: 8),
                if (fileUrl != null)
                  GestureDetector(
                    onTap: () => _previewDocument(context, fileUrl),
                    child: fileUrl.toLowerCase().endsWith('.pdf')
                        ? Container(
                            height: 120,
                            width: double.infinity,
                            color: Colors.grey.shade200,
                            child: const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.picture_as_pdf, color: Colors.red, size: 40),
                                  Text("Tap to open PDF"),
                                ],
                              ),
                            ),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              fileUrl,
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                  )
                else
                  const Text(
                    "No document uploaded",
                    style: TextStyle(color: Colors.red),
                  ),
                const SizedBox(height: 20),

                // Optional: Add a logout button
                Center(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context); // Go back or logout
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text("Logout"),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statusMessage({required IconData icon, required Color color, required String message}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: color),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(fontSize: 18),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _previewDocument(BuildContext context, String fileUrl) {
    if (fileUrl.toLowerCase().endsWith('.pdf')) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PDFViewerPage(pdfUrl: fileUrl),
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          content: Image.network(fileUrl),
        ),
      );
    }
  }
}
