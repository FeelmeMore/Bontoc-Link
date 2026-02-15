import 'package:bondoc_link_house_and_venue/landlord_pages/landlord_home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('LandlordHome loads correctly', (WidgetTester tester) async {
    // Build the LandlordHome widget wrapped in MaterialApp
    await tester.pumpWidget(const MaterialApp(home: LandlordHome()));

    // Verify that the welcome text is present
    expect(find.text('Welcome, Landlord! 👋'), findsOneWidget);

    // Verify that the "Add / Manage Properties" button exists
    expect(find.text('Add / Manage Properties'), findsOneWidget);

    // Verify that at least one recent listing is displayed (if any)
    expect(find.byType(ListTile), findsWidgets);
  });

  testWidgets('Tapping Add / Manage Properties navigates to LandlordProfile', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LandlordHome()));

    // Tap the button
    await tester.tap(find.text('Add / Manage Properties'));
    await tester.pumpAndSettle();

    // Verify that it navigated (this assumes LandlordProfile shows "Profile" in AppBar)
    expect(find.text('Profile'), findsOneWidget);
  });
}
