# 🔍 Reservation System Debug Guide

## Error Logging Implementation

Comprehensive error logging has been added to help debug reservation system issues, particularly Firebase index requirements and permission problems.

## 📊 Debug Output Locations

### 1. **Repository Level** (`ReservationRepository.dart`)
- ✅ `createReservation()` - Detailed creation process logging
- ✅ `getClientReservations()` - Stream debugging with error handling
- ✅ `getLandlordReservations()` - Stream debugging with error handling

### 2. **UI Level** 
- ✅ `ClientReservations` page - StreamBuilder state debugging
- ✅ `LandlordReservations` page - StreamBuilder state debugging  
- ✅ `ReservationDialog` - Creation process debugging

## 🔥 Firebase Index Requirements

Based on the queries used in the reservation system, the following composite indexes are required:

### **Required Indexes:**

#### 1. **Client Reservations Query**
```
Collection: Reservations
Fields:
  - clientId (Ascending)
  - createdAt (Descending)
```
**Query:** `.where('clientId', isEqualTo: userId).orderBy('createdAt', descending: true)`

#### 2. **Landlord Reservations Query**
```
Collection: Reservations  
Fields:
  - landlordId (Ascending)
  - createdAt (Descending)
```
**Query:** `.where('landlordId', isEqualTo: userId).orderBy('createdAt', descending: true)`

#### 3. **Date Availability Check**
```
Collection: Reservations
Fields:
  - propertyId (Ascending)
  - status (Ascending)
```
**Query:** `.where('propertyId', isEqualTo: propertyId).where('status', whereIn: ['pending', 'approved'])`

#### 4. **Property Reservations**
```
Collection: Reservations
Fields:
  - propertyId (Ascending) 
  - checkInDate (Ascending)
```
**Query:** `.where('propertyId', isEqualTo: propertyId).orderBy('checkInDate', descending: false)`

## 🛠️ How to Create Firebase Indexes

### Method 1: Firebase Console
1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project
3. Navigate to **Firestore Database** > **Indexes**
4. Click **Create Index**
5. Add the fields as specified above

### Method 2: Firebase CLI
```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login to Firebase
firebase login

# Initialize Firebase in your project
firebase init firestore

# Deploy indexes
firebase deploy --only firestore:indexes
```

### Method 3: Auto-generated from Error Messages
When you run the app and encounter index errors, Firebase will provide direct links to create the required indexes.

## 🔍 Debug Output Examples

### **Successful Load:**
```
🔍 [CLIENT RESERVATIONS DEBUG] StreamBuilder state:
   User ID: abc123
   Connection State: ConnectionState.active
   Has Error: false
   Has Data: true

✅ [CLIENT RESERVATIONS DEBUG] Data loaded successfully:
   Total reservations: 3
   [0] ID: res001, Status: pending, Property: Cozy Apartment
   [1] ID: res002, Status: approved, Property: Studio Unit  
   [2] ID: res003, Status: completed, Property: Family House
   Filtered reservations (all): 3
```

### **Index Error:**
```
❌ [CLIENT RESERVATIONS ERROR] Stream error occurred:
   Error Type: FirebaseException
   Error Message: The query requires an index...
   User ID: abc123

🔥 [FIREBASE INDEX REQUIRED for Client Reservations]
   Collection: Reservations
   Required Index Fields:
   1. clientId (Ascending)
   2. createdAt (Descending)

   👥 Go to Firebase Console > Firestore > Indexes
   🔗 https://console.firebase.google.com/project/YOUR_PROJECT/firestore/indexes
   ⚙️ Or run: firebase firestore:indexes
```

### **Permission Error:**
```
❌ [CLIENT RESERVATIONS ERROR] Stream error occurred:
   Error Type: FirebaseException
   Error Message: Missing or insufficient permissions...

🔒 [FIREBASE SECURITY RULES] Permission denied for client reservations
   User ID: abc123
   Check Firestore security rules for Reservations collection
```

### **Creation Success:**
```
🔍 [RESERVATION DIALOG DEBUG] Starting reservation creation...
   Property ID: prop123
   Property Title: Modern Apartment
   Current User: user456 (user@example.com)
   Check-in: 2024-01-15
   Check-out: 2024-01-20
   Guests: 2
   Total Amount: 5000.0

✅ [RESERVATION DIALOG SUCCESS] Reservation created with ID: res789
```

## 🚨 Common Error Scenarios

### 1. **Missing Composite Index**
**Error:** `The query requires an index`
**Solution:** Create the required composite index in Firebase Console
**Debug Output:** Will show exact fields needed for the index

### 2. **Security Rules Issues**
**Error:** `Missing or insufficient permissions`
**Solution:** Update Firestore security rules to allow read/write access
**Debug Output:** Will identify which collection and user ID had permission denied

### 3. **Date Availability Conflicts**
**Error:** `Dates are not available`
**Solution:** User needs to select different dates
**Debug Output:** Will show requested dates and property ID

### 4. **Data Parsing Errors**
**Error:** `Failed to parse reservation`
**Solution:** Check data format in Firestore documents
**Debug Output:** Will show document ID and raw data that failed to parse

## 📋 Security Rules Template

Here's a basic security rules template for the Reservations collection:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Reservations collection
    match /Reservations/{reservationId} {
      // Allow read/write for authenticated users
      allow read, write: if request.auth != null;
      
      // More restrictive: users can only access their own reservations
      allow read, write: if request.auth != null && 
        (resource.data.clientId == request.auth.uid || 
         resource.data.landlordId == request.auth.uid);
    }
  }
}
```

## 🔄 Testing the Debug System

1. **Run the app** and navigate to reservations pages
2. **Check console output** for debug messages
3. **Look for error patterns** and Firebase index requirements
4. **Create missing indexes** based on debug output
5. **Verify successful data loading** with success messages

## 📝 Additional Debug Commands

### Enable verbose Firebase logging:
```dart
// Add to main.dart
FirebaseFirestore.instance.settings = const Settings(
  persistenceEnabled: true,
  cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
);
```

### Check current user authentication:
```dart
print('Current User: ${FirebaseAuth.instance.currentUser?.uid}');
print('User Email: ${FirebaseAuth.instance.currentUser?.email}');
```

This comprehensive debugging system will help you identify and resolve any issues with the reservation system quickly and efficiently! 🎯