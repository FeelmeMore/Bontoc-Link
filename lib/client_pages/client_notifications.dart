// lib/client_pages/client_notifications.dart
import 'package:flutter/material.dart';
import '../widgets/client_sidebar.dart';
import '../repository/NotificationRepository.dart';
import '../data/ChatNotification.dart';
import '../data/session.dart';
import '../widgets/NotificationListItem.dart';
import '../pages/ChatScreen.dart';
import '../data/Conversation.dart';
import '../repository/ChatRepository.dart';
import '../test/notification_test_web.dart';
import '../debug/notification_inspector.dart';
import 'package:flutter/foundation.dart';

class ClientNotifications extends StatefulWidget {
  const ClientNotifications({super.key});

  @override
  State<ClientNotifications> createState() => _ClientNotificationsState();
}

class _ClientNotificationsState extends State<ClientNotifications> {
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

  void _openChatFromNotification(ChatNotification notification) async {
    // Mark notification as read
    await _notificationRepository.markNotificationAsRead(notification.id);

    // Don't open chat for legacy/system notifications
    if (notification.isLegacyNotification) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('This is a ${notification.type} notification'),
          backgroundColor: Colors.blue,
        ),
      );
      return;
    }

    // Get conversation details for chat notifications
    final conversations = await _chatRepository
        .getUserConversations(Session.currentUser!.id)
        .first;

    final conversation = conversations.firstWhere(
      (conv) => conv.id == notification.conversationId,
      orElse: () => Conversation(
        id: notification.conversationId,
        clientId: Session.currentUser!.id,
        clientName: Session.currentUser!.displayName,
        landlordId: notification.senderId,
        landlordName: notification.senderName,
        propertyId: notification.propertyId,
        propertyTitle: notification.propertyTitle,
        propertyImageUrl: notification.propertyImageUrl,
        lastMessageTime: notification.timestamp,
        lastMessage: notification.messagePreview,
        lastMessageSenderId: notification.senderId,
      ),
    );

    // Navigate to chat screen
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
      await _notificationRepository.markAllNotificationsAsRead(currentUser.id);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications marked as read'),
          backgroundColor: Colors.green,
        ),
      );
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
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 900;
    final currentUser = Session.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please login to view notifications')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      
      // Mobile: Drawer for navigation
      drawer: !isDesktop ? const Drawer(child: ClientSidePanel()) : null,
      
      // Mobile: AppBar
      appBar: !isDesktop
          ? AppBar(
              title: const Text('Notifications'),
              actions: [
                _buildActionMenu(), // Reusing the popup menu logic
              ],
            )
          : null,

      body: Row(
        children: [
          // Desktop: Fixed Sidebar
          if (isDesktop)
            const SizedBox(width: 280, child: ClientSidePanel()),
          
          // Main Content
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
                  // Desktop: Custom Header
                  if (isDesktop) _buildHeader(),
                  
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

  Widget _buildActionMenu() {
    return PopupMenuButton<String>(
      onSelected: (value) {
        switch (value) {
          case 'mark_all_read':
            _markAllAsRead();
            break;
          case 'clear_all':
            _clearAllNotifications();
            break;
          case 'test_notifications':
            if (kIsWeb) {
              NotificationTestWeb.testNotificationCreation();
              NotificationTestWeb.showWebDebuggingInstructions();
            }
            break;
          case 'inspect_data':
            if (kIsWeb) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationInspector(),
                ),
              );
            }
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
              Text('Clear all', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
        if (kIsWeb && kDebugMode) ...[
          const PopupMenuItem(
            value: 'test_notifications',
            child: Row(
              children: [
                Icon(Icons.bug_report, size: 16, color: Colors.orange),
                SizedBox(width: 8),
                Text('Test Web Notifications',
                    style: TextStyle(color: Colors.orange)),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'inspect_data',
            child: Row(
              children: [
                Icon(Icons.search, size: 16, color: Colors.purple),
                SizedBox(width: 8),
                Text('Inspect Data', style: TextStyle(color: Colors.purple)),
              ],
            ),
          ),
        ],
      ],
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.0),
        child: Icon(Icons.more_vert, color: Color(0xFF1565C0)),
      ),
    );
  }

  Widget _buildHeader() {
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
      child: Row(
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
                  'Stay updated with your conversations',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          // Debug test button for web
          if (kIsWeb && kDebugMode)
            IconButton(
              onPressed: () {
                NotificationTestWeb.testNotificationCreation();
                NotificationTestWeb.showWebDebuggingInstructions();
              },
              icon: const Icon(Icons.bug_report, color: Colors.orange),
              tooltip: 'Test Web Notifications',
            ),
          // Inspector button for web
          if (kIsWeb && kDebugMode)
            IconButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationInspector(),
                  ),
                );
              },
              icon: const Icon(Icons.search, color: Colors.purple),
              tooltip: 'Inspect Notifications Data',
            ),
          
          _buildActionMenu(),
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
            borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2),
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
              onTap: () => _openChatFromNotification(notification),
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
        final filteredNotifications = allNotifications.where((notification) {
          final query = _searchQuery.toLowerCase();
          return notification.senderName.toLowerCase().contains(query) ||
              notification.messagePreview.toLowerCase().contains(query) ||
              (notification.propertyTitle?.toLowerCase().contains(query) ??
                  false) ||
              (notification.notificationTitle.toLowerCase().contains(query)) ||
              (notification.message?.toLowerCase().contains(query) ?? false) ||
              (notification.title?.toLowerCase().contains(query) ?? false);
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
              onTap: () => _openChatFromNotification(notification),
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
            'You\'ll see notifications here when you receive messages',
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