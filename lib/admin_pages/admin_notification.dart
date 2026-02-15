import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../data/ChatMessage.dart';
import '../repository/NotificationRepository.dart';

class AdminNotificationsPage extends StatefulWidget {
  const AdminNotificationsPage({super.key});

  @override
  State<AdminNotificationsPage> createState() => _AdminNotificationsPageState();
}

class _AdminNotificationsPageState extends State<AdminNotificationsPage> {
  final TextEditingController _messageController = TextEditingController();
  final NotificationRepository _notificationRepo = NotificationRepositoryImpl();

  String? selectedLandlordId;
  String? selectedLandlordName;

  Future<void> _sendNotification() async {
    if (selectedLandlordId == null || _messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a landlord and enter a message')),
      );
      return;
    }

    final message = ChatMessage(
      id: '',
      conversationId: 'admin_to_${selectedLandlordId!}',
      senderId: 'admin',
      senderName: 'System Admin',
      senderRole: 'admin',
      receiverId: selectedLandlordId!,
      receiverName: selectedLandlordName ?? 'Landlord',
      receiverRole: 'landlord',
      message: _messageController.text.trim(),
      timestamp: DateTime.now(),
    );

    final success = await _notificationRepo.createChatNotification(
      recipientId: selectedLandlordId!,
      message: message,
      type: 'admin_notification',
    );

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ Notification sent to $selectedLandlordName')),
      );
      _messageController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Failed to send notification')),
      );
    }
  }

  Stream<QuerySnapshot> _getLandlords() {
    // Fetch all users with role == 'landlord'
    return FirebaseFirestore.instance
        .collection('Users')
        .where('role', isEqualTo: 'landlord')
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notify Landlords'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context), // ✅ back button
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Landlord',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            // 🔹 List of landlords
            StreamBuilder<QuerySnapshot>(
              stream: _getLandlords(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Text('No landlords found.');
                }

                final landlords = snapshot.data!.docs;

                return DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Choose a landlord',
                  ),
                  initialValue: selectedLandlordId,
                  items: landlords.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return DropdownMenuItem<String>(
                      value: doc.id,
                      child: Text(data['displayName'] ?? data['email'] ?? 'Unknown'),
                      onTap: () {
                        selectedLandlordName =
                            data['displayName'] ?? data['email'] ?? 'Landlord';
                      },
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedLandlordId = value;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 20),

            const Text(
              'Message to Landlord',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: _messageController,
              maxLines: 5,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Enter your message...',
              ),
            ),

            const SizedBox(height: 20),

            Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.send),
                label: const Text('Send Notification'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                ),
                onPressed: _sendNotification,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
