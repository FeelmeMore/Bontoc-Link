import 'package:flutter/material.dart';
import '../widgets/landlord_sidebar.dart';
import '../repository/NotificationRepository.dart';
import '../data/ChatNotification.dart';
import '../data/session.dart';
import '../widgets/NotificationListItem.dart';
import '../pages/ChatScreen.dart';
import '../data/Conversation.dart';
import '../repository/ChatRepository.dart';

class LandlordNotifications extends StatefulWidget {
  const LandlordNotifications({super.key});

  @override
  State<LandlordNotifications> createState() => _LandlordNotificationsState();
}

class _LandlordNotificationsState extends State<LandlordNotifications> {
  final NotificationRepositoryImpl _notificationRepository =
      NotificationRepositoryImpl();
  final ChatRepositoryImpl _chatRepository = ChatRepositoryImpl();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleNotificationTap(ChatNotification notification) async {
    print('\n🔔 [LANDLORD NOTIFICATIONS] Handling notification tap:');
    print('   Notification ID: ${notification.id}');
    print('   Type: ${notification.type}');
    print('   Is Legacy: ${notification.isLegacyNotification}');
    print('   Sender: ${notification.senderName}');

    await _notificationRepository.markNotificationAsRead(notification.id);

    if (notification.type == 'property_approved' ||
        notification.type == 'property_denied') {
      print('   📋 Property approval/denial notification - showing details');
      _showPropertyNotificationDetails(notification);
    } else if (notification.isLegacyNotification) {
      print('   📜 Legacy system notification - showing snackbar');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '${notification.notificationTitle}: ${notification.body}'),
            backgroundColor: notification.type == 'property_approved'
                ? Colors.green
                : notification.type == 'property_denied'
                    ? Colors.red
                    : Colors.blue,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } else {
      print('   💬 Chat notification - opening chat');
      _openChatFromNotification(notification);
    }
  }

  void _showPropertyNotificationDetails(ChatNotification notification) {
    final isApproved = notification.type == 'property_approved' ||
        (notification.title?.toLowerCase().contains('approved') ?? false);
    final isDenied = notification.type == 'property_denied' ||
        (notification.title?.toLowerCase().contains('denied') ?? false);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              isApproved ? Icons.check_circle : Icons.cancel,
              color: isApproved ? Colors.green : Colors.red,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                notification.notificationTitle,
                style: const TextStyle(fontSize: 18),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              notification.body,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (isApproved ? Colors.green : Colors.red)
                    .withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: (isApproved ? Colors.green : Colors.red)
                      .withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Received ${notification.relativeTime}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            if (isDenied) ...[
              const SizedBox(height: 12),
              const Text(
                'Next Steps:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '• Review the admin feedback\n• Make necessary improvements\n• Re-submit your property',
                style: TextStyle(fontSize: 14),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
          if (isApproved)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(
                    context, '/landlord_properties');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
              ),
              child: const Text(
                'View Properties',
                style: TextStyle(color: Colors.white),
              ),
            ),
          if (isDenied)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(
                    context, '/landlord_add_property');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
              ),
              child: const Text(
                'Add Property',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  void _openChatFromNotification(ChatNotification notification) async {
    await _notificationRepository.markNotificationAsRead(notification.id);

    if (notification.isLegacyNotification) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('This is a ${notification.type} notification'),
            backgroundColor: Colors.blue,
          ),
        );
      }
      return;
    }

    final conversations = await _chatRepository
        .getUserConversations(Session.currentUser!.id)
        .first;

    final conversation = conversations.firstWhere(
      (conv) => conv.id == notification.conversationId,
      orElse: () => Conversation(
        id: notification.conversationId,
        clientId: notification.senderId,
        clientName: notification.senderName,
        landlordId: Session.currentUser!.id,
        landlordName: Session.currentUser!.displayName,
        propertyId: notification.propertyId,
        propertyTitle: notification.propertyTitle,
        propertyImageUrl: notification.propertyImageUrl,
        lastMessageTime: notification.timestamp,
        lastMessage: notification.messagePreview,
        lastMessageSenderId: notification.senderId,
      ),
    );

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            conversationId: notification.conversationId,
            conversation: conversation,
          ),
        ),
      );
    }
  }

  void _markNotificationAsRead(String notificationId) async {
    await _notificationRepository.markNotificationAsRead(notificationId);
  }

  void _deleteNotification(String notificationId) async {
    await _notificationRepository.deleteNotification(notificationId);
  }

  void _markAllAsRead() async {
    final currentUser = Session.currentUser;
    if (currentUser != null) {
      await _notificationRepository
          .markAllNotificationsAsRead(currentUser.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All notifications marked as read'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  void _clearAllNotifications() async {
    final currentUser = Session.currentUser;
    if (currentUser != null) {
      // Show confirmation dialog
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Clear All Notifications'),
          content: const Text(
              'Are you sure you want to clear all notifications? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Clear All'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        await _notificationRepository.clearAllNotifications(currentUser.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('All notifications cleared'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    // Breakpoint > 900 for persistent sidebar
    bool isLargeScreen = screenWidth > 900;
    final currentUser = Session.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please login to view notifications')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      // 1. Drawer for mobile
      drawer: !isLargeScreen ? const Drawer(child: LandlordSidePanel()) : null,
      // 2. AppBar for mobile
      appBar: !isLargeScreen
          ? AppBar(
              backgroundColor: const Color(0xFF1565C0),
              title: const Text('Notifications',
                  style: TextStyle(color: Colors.white)),
              iconTheme: const IconThemeData(color: Colors.white),
              actions: [
                PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'mark_all_read':
                        _markAllAsRead();
                        break;
                      case 'clear_all':
                        _clearAllNotifications();
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'mark_all_read',
                      child: Row(
                        children: [
                          Icon(Icons.mark_email_read,
                              size: 16, color: Colors.black54),
                          SizedBox(width: 8),
                          Text('Mark all as read'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'clear_all',
                      child: Row(
                        children: [
                          Icon(Icons.clear_all, size: 16, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Clear all',
                              style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                  icon: const Icon(Icons.more_vert, color: Colors.white),
                ),
              ],
            )
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 3. Persistent Sidebar for desktop
          if (isLargeScreen)
            const SizedBox(width: 260, child: LandlordSidePanel()),

          // 4. Content Area
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFF8F9FA), Color(0xFFE9ECEF)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Column(
                children: [
                  _buildHeader(screenWidth), // Pass width for responsiveness
                  _buildSearchBar(),
                  Expanded(
                    child: _searchQuery.isEmpty
                        ? _buildNotificationsList(currentUser.id)
                        : _buildSearchResults(currentUser.id),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(double screenWidth) {
    bool isSmallScreen = screenWidth < 600;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      // Use Column on small screens to avoid overflow
      child: isSmallScreen
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1565C0).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.notifications_outlined,
                            color: Color(0xFF1565C0),
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Text(
                          'Notifications',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1565C0),
                          ),
                        ),
                      ],
                    ),
                    // Show popup menu here on small screens if AppBar is hidden (though Logic handles AppBar above)
                    // We can hide this logic if AppBar is showing, but keeping for safety.
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Stay updated with inquiries and approvals',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ],
            )
          : Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1565C0).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.notifications_outlined,
                    color: Color(0xFF1565C0),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Notifications',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1565C0),
                        ),
                      ),
                      Text(
                        'Stay updated with client inquiries and property approvals',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'mark_all_read':
                        _markAllAsRead();
                        break;
                      case 'clear_all':
                        _clearAllNotifications();
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'mark_all_read',
                      child: Row(
                        children: [
                          Icon(Icons.mark_email_read, size: 16),
                          SizedBox(width: 8),
                          Text('Mark all as read'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'clear_all',
                      child: Row(
                        children: [
                          Icon(Icons.clear_all, size: 16, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Clear all',
                              style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                  child: const Icon(Icons.more_vert,
                      color: Color(0xFF1565C0)),
                ),
              ],
            ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search notifications...',
          prefixIcon: const Icon(Icons.search, color: Color(0xFF1565C0)),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide:
                const BorderSide(color: Color(0xFF1565C0), width: 2),
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildNotificationsList(String userId) {
    return StreamBuilder<List<ChatNotification>>(
      stream: _notificationRepository.getUserNotifications(userId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorState(
              'Error loading notifications: ${snapshot.error}');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState();
        }

        final notifications = snapshot.data ?? [];

        if (notifications.isEmpty) {
          return _buildEmptyState();
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final notification = notifications[index];
            return NotificationListItem(
              notification: notification,
              currentUserId: userId,
              onTap: () => _handleNotificationTap(notification),
              onMarkAsRead: () => _markNotificationAsRead(notification.id),
              onDelete: () => _deleteNotification(notification.id),
            );
          },
        );
      },
    );
  }

  Widget _buildSearchResults(String userId) {
    return StreamBuilder<List<ChatNotification>>(
      stream: _notificationRepository.getUserNotifications(userId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorState(
              'Error loading notifications: ${snapshot.error}');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState();
        }

        final allNotifications = snapshot.data ?? [];
        final filteredNotifications =
            allNotifications.where((notification) {
          final query = _searchQuery.toLowerCase();
          return notification.senderName.toLowerCase().contains(query) ||
              notification.messagePreview.toLowerCase().contains(query) ||
              (notification.propertyTitle
                      ?.toLowerCase()
                      .contains(query) ??
                  false);
        }).toList();

        if (filteredNotifications.isEmpty) {
          return _buildNoSearchResultsState();
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: filteredNotifications.length,
          itemBuilder: (context, index) {
            final notification = filteredNotifications[index];
            return NotificationListItem(
              notification: notification,
              currentUserId: userId,
              onTap: () => _handleNotificationTap(notification),
              onMarkAsRead: () => _markNotificationAsRead(notification.id),
              onDelete: () => _deleteNotification(notification.id),
            );
          },
        );
      },
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Color(0xFF1565C0)),
          SizedBox(height: 16),
          Text('Loading notifications...'),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.notifications_off_outlined,
              size: 60,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No notifications yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You\'ll see notifications here when clients message you',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNoSearchResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No notifications found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your search terms',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 80,
            color: Colors.red.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'Something went wrong',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.red.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: TextStyle(
              fontSize: 14,
              color: Colors.red.shade500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => setState(() {}),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}