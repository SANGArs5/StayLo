import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stay_lo/features/home/presentation/screens/renter_dashboard_screen.dart';

void main() {
  testWidgets('RenterDashboardScreen renders all elements from user screenshot',
      (WidgetTester tester) async {
    // Build the RenterDashboardScreen inside a MaterialApp
    await tester.pumpWidget(
      const MaterialApp(
        home: RenterDashboardScreen(),
      ),
    );
    await tester.pump();

    // 1. Top Bar Elements
    expect(find.text('MC'), findsOneWidget); // Maya Chen avatar
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

    // 2. Greeting Header
    expect(find.text('Welcome home, Maya'), findsOneWidget);
    expect(find.text('Everything about your stay.'), findsOneWidget);

    // 3. Hero Room Card (Room 204)
    expect(find.text('LEASE ACTIVE'), findsOneWidget);
    expect(find.text('Room 204'), findsWidgets);
    expect(find.text('North House · Second floor'), findsOneWidget);
    expect(find.text('View lease'), findsOneWidget);

    // 4. Next Payment Card ($760.00 / DUE SOON)
    expect(find.text('Next payment'), findsOneWidget);
    expect(find.text('DUE SOON'), findsOneWidget);
    expect(find.text('\$760.00'), findsOneWidget);
    expect(find.text('Due Oct 5, 2025'), findsOneWidget);
    expect(find.text('View invoice & pay'), findsOneWidget);

    // 5. Quick Access Grid (2x2)
    expect(find.text('Quick access'), findsOneWidget);
    expect(find.text('What do you need?'), findsOneWidget);
    expect(find.text('Invoices'), findsWidgets);
    expect(find.text('View billing history'), findsOneWidget);
    expect(find.text('Pay rent'), findsOneWidget);
    expect(find.text('Upload your receipt'), findsOneWidget);
    expect(find.text('Report issue'), findsOneWidget);
    expect(find.text('Request maintenance'), findsOneWidget);
    expect(find.text('My lease'), findsOneWidget);
    expect(find.text('Dates and details'), findsOneWidget);

    // 6. Latest Update (Maintenance ticket)
    expect(find.text('Latest update'), findsOneWidget);
    expect(find.text('Maintenance'), findsWidgets);
    expect(find.text('Leaking kitchen tap'), findsOneWidget);
    expect(find.text('Submitted Oct 2 · Room 204'), findsOneWidget);
    expect(find.text('OPEN'), findsOneWidget);

    // 7. Bottom Navigation Bar Items
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Invoices'), findsWidgets);
    expect(find.text('Maintenance'), findsWidgets);
    expect(find.text('More'), findsOneWidget);

    // 8. Test "View lease" interaction
    await tester.tap(find.text('View lease'));
    await tester.pumpAndSettle();

    // Verify lease modal sheet opens
    expect(find.text('STAYLO RESIDENTIAL LEASE'), findsOneWidget);
    expect(find.text('Alex Morgan'), findsOneWidget);
    expect(find.text('High-Speed Wi-Fi'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);

    // Close lease modal
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // 9. Test "View invoice & pay" interaction
    await tester.tap(find.text('View invoice & pay'));
    await tester.pumpAndSettle();

    // Verify invoice modal opens matching the user's design
    expect(find.text('Monthly invoice'), findsOneWidget);
    expect(find.text('October 2025'), findsOneWidget);
    expect(find.text('INV-1048'), findsOneWidget);
    expect(find.text('Room 204'), findsWidgets);
    expect(find.text('Total due'), findsOneWidget);
    expect(find.text('\$760.00'), findsWidgets);
    expect(find.text('ALEX MORGAN'), findsOneWidget);
    expect(find.text('Upload payment receipt'), findsOneWidget);
    expect(find.text('Choose receipt'), findsOneWidget);
    expect(find.text('Submit payment'), findsOneWidget);

    // Close invoice modal
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // 10. Test Quick Access "Report issue" interaction (matching Image 2)
    await tester.tap(find.text('Report issue'));
    await tester.pumpAndSettle();

    // Verify "New maintenance request" modal sheet contents
    expect(find.text('New maintenance request'), findsOneWidget);
    expect(find.text('What needs attention?'), findsOneWidget);
    expect(find.text('Describe the issue clearly'), findsOneWidget);
    expect(find.text('Urgency'), findsOneWidget);
    expect(find.text('Attach an optional image'), findsOneWidget);
    expect(find.text('Submit request'), findsOneWidget);

    // Close modal
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // 11. Test Tab 1: "Invoices" navigation matching User's Mockup
    await tester.tap(find.byIcon(Icons.receipt_long_outlined).first);
    await tester.pumpAndSettle();

    // Verify "Invoices & receipts" screen contents
    expect(find.text('Payments'), findsOneWidget);
    expect(find.text('Invoices & receipts'), findsOneWidget);
    expect(find.text('Outstanding balance'), findsOneWidget);
    expect(find.text('Pay now'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Paid'), findsWidgets);

    // Verify Invoices list
    expect(find.text('INV-1048'), findsOneWidget);
    expect(find.text('INV-1036'), findsOneWidget);
    expect(find.text('INV-1025'), findsOneWidget);
    expect(find.text('\$754.00'), findsOneWidget);
    expect(find.text('\$748.00'), findsOneWidget);

    // 12. Test tapping "View invoice" on September 2025 (PAID invoice matching Screenshot 2)
    final viewInvoiceButtons = find.text('View invoice');
    expect(viewInvoiceButtons, findsNWidgets(3));
    await tester.tap(viewInvoiceButtons.at(1)); // Second card is September 2025
    await tester.pumpAndSettle();

    // Verify September 2025 invoice modal
    expect(find.text('September 2025'), findsOneWidget);
    expect(find.text('Room 204'), findsOneWidget);
    expect(find.text('\$754.00'), findsWidgets);
    expect(find.text('ALEX MORGAN'), findsOneWidget);
    // Paid invoice should NOT have upload payment receipt section
    expect(find.text('Upload payment receipt'), findsNothing);

    // Close invoice modal
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // 13. Test Tab 2: "Maintenance" navigation matching User's Maintenance Screenshot (Image 1)
    await tester.tap(find.byIcon(Icons.mode_edit_outline_rounded).first);
    await tester.pumpAndSettle();

    // Verify Maintenance requests screen elements
    expect(find.text('Support'), findsOneWidget);
    expect(find.text('Maintenance requests'), findsOneWidget);
    expect(find.text('New request'), findsOneWidget);
    expect(find.text('Open'), findsWidgets);
    expect(find.text('Resolved'), findsWidgets);

    // Verify Ticket Cards
    expect(find.text('MT-026 · Oct 2'), findsOneWidget);
    expect(find.text('Leaking kitchen tap'), findsOneWidget);
    expect(find.text('MT-021 · Sep 14'), findsOneWidget);
    expect(find.text('Window lock replacement'), findsOneWidget);
    expect(find.text('MEDIUM'), findsOneWidget);
    expect(find.text('LOW'), findsOneWidget);

    // Test "+ New request" button opens the request modal
    await tester.tap(find.text('New request'));
    await tester.pumpAndSettle();
    expect(find.text('New maintenance request'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // 14. Test Tab 3: "More" navigation matching User's Mockup (Screenshot 2)
    await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
    await tester.pumpAndSettle();

    // Verify "More" menu screen elements
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('More'), findsWidgets);
    expect(find.text('Maya Chen'), findsOneWidget);
    expect(find.text('Renter · Room 204'), findsOneWidget);
    expect(find.text('Lease information'), findsOneWidget);
    expect(find.text('Payment history'), findsOneWidget);
    expect(find.text('Maintenance requests'), findsWidgets);
    expect(find.text('Secure logout'), findsOneWidget);

    // 15. Test tapping "Lease information" opens Screenshot 1 design
    await tester.tap(find.text('Lease information'));
    await tester.pumpAndSettle();

    // Verify "Lease information" screen elements
    expect(find.text('Your stay'), findsOneWidget);
    expect(find.text('Lease information'), findsOneWidget);
    expect(find.text('Current lease'), findsOneWidget);
    expect(find.text('ACTIVE'), findsOneWidget);
    expect(find.text('Jan 1, 2025'), findsOneWidget);
    expect(find.text('Dec 31, 2025'), findsOneWidget);
    expect(find.text('Monthly rent'), findsOneWidget);
    expect(find.text('\$720.00'), findsOneWidget);
    expect(find.text('Landlord'), findsOneWidget);
    expect(find.text('Alex Morgan'), findsOneWidget);
    expect(find.text('Payment due'), findsOneWidget);
    expect(find.text('5th of each month'), findsOneWidget);
    expect(find.text('Property address'), findsOneWidget);
    expect(find.text('128 North Street, North House'), findsOneWidget);

    // Tap "Your stay" to return to More menu
    await tester.tap(find.text('Your stay'));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsOneWidget);
  });
}

