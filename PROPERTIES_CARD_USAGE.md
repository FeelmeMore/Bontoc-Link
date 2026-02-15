# PropertiesCard Widget Usage Guide

## Overview
The enhanced PropertiesCard widget now supports additional action buttons for review, reserve/rent, and chat functionality, providing a more comprehensive user experience for property listings.

## New Features Added
1. **Review Button** - Allows users to review properties they've experienced
2. **Reserve/Rent Button** - Primary action for booking properties
3. **Chat Button** - Direct communication with property owners
4. **Rating Display** - Shows average rating and review count when available
5. **Improved UI Design** - Modern Material Design with better visual hierarchy

## Widget Parameters

### Required Parameters
- `property` (Property) - The property object to display

### Optional Action Callbacks
- `onEdit` (VoidCallback?) - Admin/Landlord edit functionality
- `onDelete` (VoidCallback?) - Admin/Landlord delete functionality  
- `onApprove` (VoidCallback?) - Admin approval functionality
- `onDenied` (VoidCallback?) - Admin denial functionality
- `onReview` (VoidCallback?) - **NEW** - Client review functionality
- `onReserve` (VoidCallback?) - **NEW** - Client reservation functionality
- `onChat` (VoidCallback?) - **NEW** - Client chat functionality

## Usage Examples

### For Client Pages (Property Browsing)
```dart
PropertiesCard(
  property: property,
  onReserve: () {
    // Navigate to reservation page or show booking dialog
    Navigator.push(context, MaterialPageRoute(
      builder: (context) => ReservationPage(property: property)
    ));
  },
  onChat: () {
    // Navigate to chat page with property owner
    Navigator.push(context, MaterialPageRoute(
      builder: (context) => ChatPage(
        recipientId: property.ownerId,
        propertyTitle: property.title
      )
    ));
  },
  onReview: () {
    // Show review dialog or navigate to review page
    showDialog(
      context: context,
      builder: (context) => ReviewDialog(property: property)
    );
  },
)
```

### For Admin Pages (Property Management)
```dart
PropertiesCard(
  property: property,
  onApprove: () async {
    await propertiesRepository.approveProperty(property.id);
  },
  onDenied: () async {
    await propertiesRepository.denyProperty(property.id);
  },
  onDelete: () async {
    await propertiesRepository.deleteProperty(property.id);
  },
)
```

### For Landlord Pages (Property Listing Management)
```dart
PropertiesCard(
  property: property,
  onEdit: () {
    Navigator.push(context, MaterialPageRoute(
      builder: (context) => EditPropertyPage(property: property)
    ));
  },
  onDelete: () async {
    await propertiesRepository.deleteProperty(property.id);
  },
)
```

## UI Design Features

### Primary Action Buttons (Client-facing)
- **Reserve Button** - Green, full-width button with calendar icon
- **Chat Button** - Blue, full-width button with chat icon  
- **Review Button** - Orange, circular button with star icon

### Secondary Action Buttons (Admin/Landlord)
- Compact buttons with outlined style
- Color-coded for different actions (Edit: Blue, Delete: Red, Approve: Green, Deny: Orange)

### Rating Display
- Shows when property has reviews
- Displays average rating with star icon
- Shows total review count
- Styled container with rounded corners

### Visual Enhancements
- Elevated card with shadow
- Rounded corners (16px radius)
- Price and type badges overlay on image
- Improved typography hierarchy
- Dark mode support
- Better spacing and padding

## Implementation Notes

1. The widget automatically determines which button sections to show based on provided callbacks
2. Client action buttons are displayed prominently above admin action buttons
3. Rating section only appears when the property has reviews
4. All buttons include proper Material Design ripple effects
5. Web-optimized for Flutter web deployment

## Future Enhancements
- Integration with actual reservation system
- Real-time chat functionality
- Review system with ratings
- Bookmark/favorites functionality
- Share property feature