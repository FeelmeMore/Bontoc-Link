# 🔔 Real-Time Chat Notification System

## Overview
A comprehensive notification system that automatically notifies landlords and clients when they receive messages in the chat system. Notifications are displayed in a dedicated notifications section with real-time updates.

## 🚀 Features

### **Real-Time Notifications**
- **Automatic notification creation** when messages are sent
- **Real-time updates** using Firebase Firestore streams
- **Duplicate prevention** to avoid notification spam
- **Property context** included in notifications

### **Smart Notification Management**
- **Mark as read/unread** functionality
- **Search and filter** notifications
- **Bulk actions** (mark all as read, clear all)
- **Direct navigation** to chat from notifications

### **Clean Architecture**
- **Repository pattern** for clean separation of concerns
- **Reactive streams** for real-time updates
- **Type-safe models** with comprehensive data validation
- **Web-optimized debug logging**

## 📁 System Components

### **1. Data Models**

#### **ChatNotification** (`lib/data/ChatNotification.dart`)
```dart
class ChatNotification {
  final String id;
  final String userId; // Recipient
  final String senderId; // Sender
  final String senderName;
  final String senderRole; // 'client' or 'landlord'
  final String conversationId;
  final String messageId;
  final String messagePreview; // First 100 chars
  final String? propertyId;
  final String? propertyTitle;
  final String? propertyImageUrl;
  final DateTime timestamp;
  final bool isRead;
  final String type; // 'new_message', 'conversation_started'
  final Map<String, dynamic> metadata;
}
```

**Key Features:**
- **Property context preservation** for property-related chats
- **Message preview** with smart truncation
- **Relative time display** (e.g., "2 minutes ago")
- **Automatic title and body generation** based on context

### **2. Repository Layer**

#### **NotificationRepository** (`lib/repository/NotificationRepository.dart`)
```dart
abstract class NotificationRepository {
  Stream<List<ChatNotification>> getUserNotifications(String userId);
  Future<bool> createChatNotification({...});
  Future<bool> markNotificationAsRead(String notificationId);
  Future<bool> markAllNotificationsAsRead(String userId);
  Future<int> getUnreadNotificationCount(String userId);
  Future<bool> deleteNotification(String notificationId);
  Future<bool> clearAllNotifications(String userId);
}
```

**Key Features:**
- **Real-time streams** for live notification updates
- **Duplicate prevention** with time-based filtering
- **Batch operations** for performance
- **Clean error handling** with debug logging

### **3. UI Components**

#### **NotificationListItem** (`lib/widgets/NotificationListItem.dart`)
- **Modern Material Design** with elevation and shadows
- **Property context display** with images
- **Interactive actions** (mark as read, delete)
- **Sender role indicators** (client/landlord icons)
- **Smart truncation** for long messages

#### **Notification Pages**
- **ClientNotifications** (`lib/client_pages/client_notifications.dart`)
- **LandlordNotifications** (`lib/landlord_pages/landlord_notifications.dart`)

**Features:**
- **Search functionality** across sender, message, and property
- **Real-time updates** with StreamBuilder
- **Bulk actions** (mark all as read, clear all)
- **Direct chat navigation** from notifications
- **Empty states** with helpful messaging

## 🔧 Integration Points

### **Automatic Notification Creation**

#### **Message Notifications**
When a message is sent through `ChatRepository.sendMessage()`:
1. **Message is saved** to Firestore
2. **Conversation is updated** with last message info
3. **Notification is automatically created** for the recipient
4. **Property context is preserved** from conversation data

#### **Conversation Start Notifications**
When a new conversation is created:
1. **Conversation is saved** to Firestore
2. **Notification is sent to landlord** about new client inquiry
3. **Property context is included** if conversation is property-related

### **ChatRepository Integration**
```dart
// Automatic notification creation in sendMessage
await batch.commit();

// Create notification for the receiver
final messageWithId = message.copyWith(id: messageRef.id);
await _createMessageNotification(messageWithId);
```

### **Navigation Integration**
Both client and landlord sidebars include:
```dart
ListTile(
  leading: const Icon(Icons.notifications),
  title: const Text('Notifications'),
  onTap: () => _go(context, const ClientNotifications()),
),
```

## 🔗 Firebase Firestore Structure

### **ChatNotifications Collection**
```javascript
ChatNotifications/{notificationId} {
  userId: "user123",           // Recipient ID
  senderId: "sender456",       // Sender ID
  senderName: "John Doe",      // Sender display name
  senderRole: "client",        // 'client' or 'landlord'
  conversationId: "conv789",   // Related conversation
  messageId: "msg012",         // Related message
  messagePreview: "Hello, I'm interested...", // First 100 chars
  propertyId: "prop345",       // Optional: related property
  propertyTitle: "Modern Apartment", // Optional: property name
  propertyImageUrl: "https://...", // Optional: property image
  timestamp: Timestamp,        // When notification was created
  isRead: false,              // Read status
  type: "new_message",        // Notification type
  metadata: {                 // Additional data
    receiverId: "user123",
    receiverName: "Jane Smith",
    receiverRole: "client"
  }
}
```

### **Required Firestore Indexes**
```json
{
  "indexes": [
    {
      "collectionGroup": "ChatNotifications",
      "fields": [
        {"fieldPath": "userId", "order": "ASCENDING"},
        {"fieldPath": "timestamp", "order": "DESCENDING"}
      ]
    },
    {
      "collectionGroup": "ChatNotifications", 
      "fields": [
        {"fieldPath": "userId", "order": "ASCENDING"},
        {"fieldPath": "isRead", "order": "ASCENDING"}
      ]
    },
    {
      "collectionGroup": "ChatNotifications",
      "fields": [
        {"fieldPath": "conversationId", "order": "ASCENDING"},
        {"fieldPath": "timestamp", "order": "DESCENDING"}
      ]
    }
  ]
}
```

## 🎯 User Experience Flow

### **For Clients:**
1. **Send message** to landlord about property
2. **Landlord receives notification** with property context
3. **Landlord clicks notification** → opens chat
4. **Landlord replies** → client gets notification
5. **Real-time updates** throughout the conversation

### **For Landlords:**
1. **Client starts conversation** about property
2. **Automatic notification** with client info and property details
3. **Click notification** → jump directly to chat
4. **All subsequent messages** trigger notifications
5. **Manage notifications** with bulk actions

## 💡 Smart Features

### **Duplicate Prevention**
- **Time-based filtering**: No duplicate notifications within 1 minute
- **Conversation-based**: Prevents spam from same conversation
- **Efficient queries**: Minimizes database reads

### **Property Context Preservation**
- **Property information** included in notifications
- **Property images** displayed in notification items
- **Direct property reference** for easy identification

### **Performance Optimizations**
- **Stream limitations**: Maximum 50 recent notifications
- **Efficient indexing**: Optimized Firestore queries
- **Batch operations**: Bulk mark as read/delete
- **Lazy loading**: Only load notifications when needed

## 🔍 Debug & Monitoring

### **Debug Logging**
- **Web-optimized logging** with Firebase console links
- **Performance tracking** with timing information
- **Error handling** with detailed error messages
- **Query monitoring** for optimization

### **Debug Output Example**
```
💬 WEB CHAT DEBUG: Notification created for message
🔗 Conversation: https://console.firebase.google.com/project/bontocdb/firestore/data/Conversations/conv123
📨 Message: https://console.firebase.google.com/project/bontocdb/firestore/data/Messages/msg456
📊 Data: {notificationId: notif789, recipientId: user123, duration: 245ms}
```

## 🚀 Usage Examples

### **Check Unread Count**
```dart
final unreadCount = await notificationRepository
    .getUnreadNotificationCount(userId);
print('You have $unreadCount unread notifications');
```

### **Mark All as Read**
```dart
await notificationRepository.markAllNotificationsAsRead(userId);
```

### **Real-Time Notification Stream**
```dart
StreamBuilder<List<ChatNotification>>(
  stream: notificationRepository.getUserNotifications(userId),
  builder: (context, snapshot) {
    final notifications = snapshot.data ?? [];
    return ListView.builder(
      itemCount: notifications.length,
      itemBuilder: (context, index) {
        return NotificationListItem(
          notification: notifications[index],
          onTap: () => navigateToChat(notifications[index]),
        );
      },
    );
  },
);
```

## 🔧 Setup Instructions

### **1. Deploy Firestore Indexes**
```bash
firebase deploy --only firestore:indexes
```

### **2. Test Notification Flow**
1. **Send a message** between client and landlord
2. **Check notifications page** for automatic notification
3. **Click notification** to navigate to chat
4. **Verify property context** is preserved

### **3. Monitor Performance**
- **Use debug panel** for Firebase console access
- **Check browser console** for detailed logs
- **Monitor Firestore usage** for optimization opportunities

This notification system provides a seamless, real-time communication experience that keeps both clients and landlords informed about their conversations while maintaining clean architecture and optimal performance! 🔔