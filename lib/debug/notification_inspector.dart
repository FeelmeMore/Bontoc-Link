import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../data/session.dart';
import '../data/ChatNotification.dart';
import '../helpers/web_debug_helper.dart';

/// Debug tool to inspect notifications collection data
class NotificationInspector extends StatefulWidget {
  const NotificationInspector({super.key});

  @override
  State<NotificationInspector> createState() => _NotificationInspectorState();
}

class _NotificationInspectorState extends State<NotificationInspector> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoading = false;
  List<Map<String, dynamic>> _rawNotifications = [];
  List<ChatNotification> _parsedNotifications = [];
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _currentUserId = Session.currentUser?.id;
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    if (_currentUserId == null) return;

    setState(() => _isLoading = true);

    try {
      print('🔍 INSPECTOR: Loading notifications for user: $_currentUserId');

      // Get all notifications for current user
      final querySnapshot = await _firestore
          .collection('ChatNotifications')
          .where('userId', isEqualTo: _currentUserId)
          .orderBy('timestamp', descending: true)
          .get();

      print('🔍 INSPECTOR: Found ${querySnapshot.docs.length} raw documents');

      _rawNotifications = querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id; // Add document ID
        return data;
      }).toList();

      // Try to parse each notification
      _parsedNotifications = [];
      for (final doc in querySnapshot.docs) {
        try {
          final notification = ChatNotification.fromFirestore(doc);
          _parsedNotifications.add(notification);
          print('✅ INSPECTOR: Successfully parsed notification ${doc.id}');
        } catch (e) {
          print('❌ INSPECTOR: Failed to parse notification ${doc.id}: $e');
          print('❌ INSPECTOR: Document data: ${doc.data()}');
        }
      }

      print(
          '🔍 INSPECTOR: Successfully parsed ${_parsedNotifications.length} notifications');

      if (kIsWeb) {
        WebDebugHelper.logQueryDebugWeb(
          collection: 'ChatNotifications',
          query: 'userId == $_currentUserId, orderBy: timestamp desc',
          resultCount: querySnapshot.docs.length,
        );
      }
    } catch (e) {
      print('❌ INSPECTOR: Error loading notifications: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUserId == null) {
      return const Scaffold(
        body: Center(child: Text('Please login to inspect notifications')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('🔍 Notification Inspector'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loadNotifications,
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload Notifications',
          ),
          if (kIsWeb)
            IconButton(
              onPressed: () {
                WebDebugHelper.openFirebaseConsoleWeb(
                  WebDebugType.collection,
                  'ChatNotifications',
                );
              },
              icon: const Icon(Icons.open_in_browser),
              tooltip: 'Open Firebase Console',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryCard(),
                  const SizedBox(height: 20),
                  _buildRawDataSection(),
                  const SizedBox(height: 20),
                  _buildParsedDataSection(),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.analytics, color: Color(0xFF1565C0)),
                SizedBox(width: 8),
                Text(
                  'Collection Summary',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildSummaryRow('Current User ID', _currentUserId!),
            _buildSummaryRow(
                'Raw Documents Found', '${_rawNotifications.length}'),
            _buildSummaryRow(
                'Successfully Parsed', '${_parsedNotifications.length}'),
            _buildSummaryRow(
                'Parse Success Rate',
                _rawNotifications.isEmpty
                    ? '0%'
                    : '${((_parsedNotifications.length / _rawNotifications.length) * 100).toStringAsFixed(1)}%'),
            const SizedBox(height: 12),
            if (kIsWeb)
              ElevatedButton.icon(
                onPressed: () {
                  WebDebugHelper.openFirebaseConsoleWeb(
                    WebDebugType.collection,
                    'ChatNotifications',
                  );
                },
                icon: const Icon(Icons.open_in_browser),
                label: const Text('Open in Firebase Console'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1565C0),
                  foregroundColor: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Text(value, style: const TextStyle(fontFamily: 'monospace')),
        ],
      ),
    );
  }

  Widget _buildRawDataSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.data_object, color: Colors.orange),
                SizedBox(width: 8),
                Text(
                  'Raw Firestore Data',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_rawNotifications.isEmpty)
              const Text('No raw notifications found')
            else
              ..._rawNotifications.map(
                  (notification) => _buildRawNotificationCard(notification)),
          ],
        ),
      ),
    );
  }

  Widget _buildRawNotificationCard(Map<String, dynamic> data) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey.shade50,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Document ID: ${data['id']}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          const SizedBox(height: 8),
          ...data.entries.where((e) => e.key != 'id').map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      '${entry.key}:',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${entry.value}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildParsedDataSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text(
                  'Parsed Notifications',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_parsedNotifications.isEmpty)
              const Text('No successfully parsed notifications')
            else
              ..._parsedNotifications.map(
                  (notification) => _buildParsedNotificationCard(notification)),
          ],
        ),
      ),
    );
  }

  Widget _buildParsedNotificationCard(ChatNotification notification) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.green.shade300),
        borderRadius: BorderRadius.circular(8),
        color: Colors.green.shade50,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                notification.isLegacyNotification
                    ? Icons.admin_panel_settings
                    : Icons.message,
                size: 16,
                color: notification.isLegacyNotification
                    ? Colors.orange
                    : Colors.blue,
              ),
              const SizedBox(width: 8),
              Text(
                notification.isLegacyNotification
                    ? 'Legacy Notification'
                    : 'Chat Notification',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: notification.isLegacyNotification
                      ? Colors.orange
                      : Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildParsedRow('ID', notification.id),
          _buildParsedRow('Title', notification.notificationTitle),
          _buildParsedRow('Body', notification.body),
          _buildParsedRow('Type', notification.type),
          _buildParsedRow('Is Read', notification.isRead.toString()),
          _buildParsedRow('Sender',
              '${notification.senderName} (${notification.senderRole})'),
          _buildParsedRow('Time', notification.relativeTime),
          if (notification.propertyTitle != null)
            _buildParsedRow('Property', notification.propertyTitle!),
        ],
      ),
    );
  }

  Widget _buildParsedRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
