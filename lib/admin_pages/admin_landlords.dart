import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/admin_sidebar.dart'; // Ensure this import is correct
import 'PDFViewerPage.dart'; // Ensure this exists

class AdminLandlordsPage extends StatefulWidget {
  const AdminLandlordsPage({super.key});

  @override
  State<AdminLandlordsPage> createState() => _AdminLandlordsPageState();
}

class _AdminLandlordsPageState extends State<AdminLandlordsPage> {
  // Method to preview documents
  void _previewDocument(BuildContext context, String fileUrl) {
    if (fileUrl.toLowerCase().endsWith('.pdf')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PDFViewerPage(pdfUrl: fileUrl)),
      );
    } else {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          content: Image.network(fileUrl),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            )
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isLargeScreen = screenWidth > 800;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      drawer: !isLargeScreen ? const Drawer(child: AdminSidePanel()) : null,
      appBar: !isLargeScreen
          ? AppBar(
              title: const Text('Landlord Verification'),
              backgroundColor: const Color(0xFF1565C0),
              foregroundColor: Colors.white,
            )
          : null,
      body: Row(
        children: [
          if (isLargeScreen)
            SizedBox(
              width: screenWidth * 0.2,
              child: const AdminSidePanel(),
            ),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Landlord Approvals',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Review business permits and approve landlord accounts.',
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.7,
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .where('role', isEqualTo: 'landlord')
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return Center(child: Text('Error: ${snapshot.error}'));
                          }
                          if (!snapshot.hasData) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          final docs = snapshot.data!.docs;
                          if (docs.isEmpty) {
                            return const Center(child: Text('No landlords found'));
                          }
                          return ListView.builder(
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final data = docs[index].data() as Map<String, dynamic>;
                              final status = data['status'] ?? 'pending';
                              final fileUrl = data['permitOrTinUrl'];
                              final fullName = "${data['firstName'] ?? ''} "
                                      "${data['middleInitial'] ?? ''} "
                                      "${data['lastName'] ?? ''} "
                                      "${data['nameExtension'] ?? ''}"
                                  .replaceAll(RegExp(r'\s+'), ' ')
                                  .trim();
                              final address = [
                                data['sitio'] ?? '',
                                data['barangay'] ?? '',
                                data['municipality'] ?? '',
                                data['province'] ?? ''
                              ].where((e) => e.isNotEmpty).join(', ');
                              return Card(
                                margin: const EdgeInsets.only(bottom: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 2,
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              fullName.isEmpty ? 'Unknown Name' : fullName,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          _buildStatusBadge(status),
                                        ],
                                      ),
                                      const Divider(height: 24),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            flex: 3,
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                _buildInfoRow(Icons.email, data['email']),
                                                _buildInfoRow(Icons.phone, data['mobile']),
                                                _buildInfoRow(Icons.location_on, address),
                                              ],
                                            ),
                                          ),
                                          if (fileUrl != null)
                                            Expanded(
                                              flex: 1,
                                              child: GestureDetector(
                                                onTap: () => _previewDocument(context, fileUrl),
                                                child: Column(
                                                  children: [
                                                    Container(
                                                      height: 80,
                                                      decoration: BoxDecoration(
                                                        color: Colors.grey.shade200,
                                                        borderRadius: BorderRadius.circular(8),
                                                        border: Border.all(color: Colors.grey.shade300),
                                                      ),
                                                      child: Center(
                                                        child: Icon(
                                                          fileUrl.endsWith('.pdf') ? Icons.picture_as_pdf : Icons.image,
                                                          color: fileUrl.endsWith('.pdf') ? Colors.red : Colors.blue,
                                                          size: 32,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    const Text(
                                                      'View Document',
                                                      style: TextStyle(fontSize: 12, color: Colors.blue),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      if (status == 'pending') ...[
                                        const SizedBox(height: 20),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            OutlinedButton.icon(
                                              onPressed: () => docs[index].reference.update({'status': 'rejected'}),
                                              icon: const Icon(Icons.close, color: Colors.red),
                                              label: const Text('Reject', style: TextStyle(color: Colors.red)),
                                              style: OutlinedButton.styleFrom(
                                                side: const BorderSide(color: Colors.red),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            ElevatedButton.icon(
                                              onPressed: () => docs[index].reference.update({'status': 'approved'}),
                                              icon: const Icon(Icons.check, color: Colors.white),
                                              label: const Text('Approve', style: TextStyle(color: Colors.white)),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.green,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ]
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'approved': color = Colors.green; break;
      case 'rejected': color = Colors.red; break;
      default: color = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value ?? 'N/A',
              style: const TextStyle(fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}