import 'package:flutter_test/flutter_test.dart';
import 'package:stay_lo/app/app.dart';
import 'package:stay_lo/app/routes/app_routes.dart';

void main() {
  testWidgets('StayLo 4-screen Onboarding, Auth, and Forgot Password flow test',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StayLoApp(initialRoute: AppRoutes.onboarding));
    await tester.pump();

    // Verify Screen 1 (Logo card + Room rentals, made simple)
    expect(find.text('WELCOME TO STAYLO'), findsOneWidget);
    expect(find.text('Room rentals, made\nsimple.'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Skip introduction'), findsOneWidget);

    // Tap "Continue" to advance to Screen 2
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Verify Screen 2
    expect(find.text('Every rental, all in one\nplace.'), findsOneWidget);

    // Tap "Continue" to advance to Screen 3
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Verify Screen 3
    expect(find.text('CLEAR & SIMPLE'), findsOneWidget);
    expect(find.text('Payments that stay\ntransparent.'), findsOneWidget);

    // Tap "Continue" to advance to Screen 4
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Verify Screen 4
    expect(find.text('HELP, WITHOUT THE WAIT'), findsOneWidget);
    expect(find.text('Maintenance made\neasier.'), findsOneWidget);
    expect(find.text("I'm a landlord"), findsOneWidget);
    expect(find.text("I'm a renter"), findsOneWidget);
    expect(find.text('Use an existing account'), findsOneWidget);

    // Tap "Use an existing account" to open Sign In screen
    await tester.tap(find.text('Use an existing account'));
    await tester.pumpAndSettle();

    // Verify Sign In screen
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Room 204'), findsOneWidget);
    expect(find.text('Remember me'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);

    // Tap "Forgot password?" to test the 3-step Forgot Password flow
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    // Verify Step 1 (Image 1)
    expect(find.text('STEP 1 OF 3'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Send reset code'), findsOneWidget);

    // Tap "Send reset code" to advance to Step 2
    await tester.tap(find.text('Send reset code'));
    await tester.pumpAndSettle();

    // Verify Step 2 (Image 2)
    expect(find.text('STEP 2 OF 3'), findsOneWidget);
    expect(find.text('Check your inbox.'), findsOneWidget);
    expect(find.text('Verification code'), findsOneWidget);
    expect(find.text('Verify code'), findsOneWidget);

    // Tap "Verify code" to advance to Step 3
    await tester.tap(find.text('Verify code'));
    await tester.pumpAndSettle();

    // Verify Step 3 (Image 3)
    expect(find.text('STEP 3 OF 3'), findsOneWidget);
    expect(find.text('Set a new password.'), findsOneWidget);
    expect(find.text('New Password'), findsOneWidget);
    expect(find.text('Confirm new password'), findsOneWidget);
    expect(find.text('Reset password'), findsOneWidget);
  });

  testWidgets('StayLo Landlord Dashboard screen UI elements test',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StayLoApp());
    await tester.pumpAndSettle();

    // Skip to slide 4
    await tester.tap(find.text('Skip introduction'));
    await tester.pumpAndSettle();

    // Tap "Use an existing account" to open Sign In screen
    await tester.tap(find.text('Use an existing account'));
    await tester.pumpAndSettle();

    // Tap Sign in button to enter Landlord Home Dashboard
    await tester.tap(find.text('Sign in').last);
    await tester.pumpAndSettle();

    // Verify Landlord Dashboard Header
    expect(find.text('Good morning, Alex'), findsOneWidget);
    expect(find.text('Your rentals at a glance.'), findsOneWidget);

    // Verify Financial Overview Card
    expect(find.text('Expected this month'), findsOneWidget);
    expect(find.text(r'$8,420'), findsOneWidget);
    expect(find.text('October 2025'), findsOneWidget);
    expect(find.text(r'$7,010'), findsOneWidget);
    expect(find.text('Collected'), findsOneWidget);
    expect(find.text(r'$1,410'), findsOneWidget);
    expect(find.text('Outstanding'), findsOneWidget);
    expect(find.text('83%'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);

    // Verify Manage Property Grid
    expect(find.text('Manage'), findsOneWidget);
    expect(find.text('Your property'), findsOneWidget);
    expect(find.text('Rooms'), findsWidgets);
    expect(find.text('12 total · 10 occupied'), findsOneWidget);
    expect(find.text('Leases'), findsOneWidget);
    expect(find.text('10 active agreements'), findsOneWidget);
    expect(find.text('Invoices'), findsOneWidget);
    expect(find.text('3 awaiting payment'), findsOneWidget);
    expect(find.text('Maintenance'), findsOneWidget);
    expect(find.text('2 open requests'), findsOneWidget);

    // Verify Portfolio / Occupancy Overview
    expect(find.text('Portfolio'), findsOneWidget);
    expect(find.text('Occupancy overview'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Total rooms'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('Occupied'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Available'), findsOneWidget);

    // Verify Action Banner
    expect(find.text('3 payment slips to review'), findsOneWidget);
    expect(find.text('Verify receipts before marking invoices paid.'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);

    // Verify Bottom Navigation Bar
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Payments'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);

    // Tap "Rooms" on the 2x2 grid to navigate to the Rooms screen
    await tester.tap(find.text('12 total · 10 occupied'));
    await tester.pumpAndSettle();

    // Verify Room management Header
    expect(find.text('Room management'), findsOneWidget);
    expect(find.text('Your rooms'), findsOneWidget);
    expect(find.text('Add room'), findsOneWidget);

    // Verify 3 Room Stat Cards
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Maintenance'), findsWidgets);

    // Verify Room Cards from the screenshot
    expect(find.text('Room 204'), findsOneWidget);
    expect(find.text('OCCUPIED'), findsOneWidget);
    expect(find.text('Maya Chen'), findsOneWidget);

    expect(find.text('Room 305'), findsOneWidget);
    expect(find.text('AVAILABLE'), findsOneWidget);
    expect(find.text('No renter'), findsOneWidget);

    expect(find.text('Room 412'), findsOneWidget);
    expect(find.text('MAINTENANCE'), findsOneWidget);
    expect(find.text('Ethan Cole'), findsOneWidget);

    // Tap "+ Add room" button to open Add Room modal sheet
    await tester.tap(find.text('Add room'));
    await tester.pumpAndSettle();

    // Verify Add Room Modal Sheet fields matching user screenshot
    expect(find.text('Create new'), findsOneWidget);
    expect(find.text('Room'), findsWidgets);
    expect(find.text('Close'), findsOneWidget);
    expect(find.text('Room number'), findsOneWidget);
    expect(find.text('Building name'), findsOneWidget);
    expect(find.text('Monthly rent'), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Available'), findsWidgets);
    expect(find.text('Save room'), findsOneWidget);

    // Tap Save room
    await tester.tap(find.text('Save room'));
    await tester.pumpAndSettle();

    // Go back to Overview tab
    await tester.tap(find.text('Overview'));
    await tester.pumpAndSettle();

    // Tap "Leases" on the 2x2 grid to navigate to Lease Assignments screen
    await tester.tap(find.text('10 active agreements'));
    await tester.pumpAndSettle();

    // Verify Lease assignments Header matching user screenshot
    expect(find.text('Lease management'), findsOneWidget);
    expect(find.text('Lease\nassignments'), findsOneWidget);
    expect(find.text('New lease'), findsOneWidget);

    // Verify Filter Chips
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Terminated'), findsOneWidget);

    // Verify Lease Cards
    expect(find.text('Jan 1 – Dec 31, 2025'), findsOneWidget);
    expect(find.text('ACTIVE'), findsWidgets);
    expect(find.text('TERMINATED'), findsOneWidget);

    // Tap "+ New lease" button to open Create new Lease modal sheet
    await tester.tap(find.text('New lease'));
    await tester.pumpAndSettle();

    // Verify Create new Lease modal fields
    expect(find.text('Lease'), findsWidgets);
    expect(find.text('Start date'), findsOneWidget);
    expect(find.text('End date'), findsOneWidget);
    expect(find.text('Save lease'), findsOneWidget);

    // Tap Save lease
    await tester.tap(find.text('Save lease'));
    await tester.pumpAndSettle();

    // Go to Payments & Invoices screen via bottom navigation
    await tester.tap(find.text('Payments'));
    await tester.pumpAndSettle();

    // Verify Payments & invoices Header matching user screenshot
    expect(find.text('Invoice management'), findsOneWidget);
    expect(find.text('Payments & invoices'), findsOneWidget);
    expect(find.text('Invoice'), findsOneWidget);

    // Verify Filter Chips
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Rejected'), findsOneWidget);

    // Verify Invoice Cards matching the user's latest screenshot
    expect(find.text('INV-1048'), findsOneWidget);
    expect(find.text('Maya Chen'), findsWidgets);
    expect(find.text('PENDING'), findsOneWidget);
    expect(find.text(r'$760'), findsOneWidget);
    expect(find.text('View invoice'), findsWidgets);
    expect(find.text('Verify payment'), findsOneWidget);

    expect(find.text('INV-1047'), findsOneWidget);
    expect(find.text('Ethan Cole'), findsWidgets);
    expect(find.text('PAID'), findsOneWidget);
    expect(find.text(r'$845'), findsOneWidget);

    expect(find.text('INV-1046'), findsOneWidget);
    expect(find.text('Lena Park'), findsOneWidget);
    expect(find.text('REJECTED'), findsOneWidget);
    expect(find.text(r'$710'), findsOneWidget);

    // Tap "View invoice" to open invoice details modal matching user screenshot
    await tester.tap(find.text('View invoice').first);
    await tester.pumpAndSettle();
    expect(find.text('STAYLO MONTHLY INVOICE'), findsOneWidget);
    expect(find.text('Billing period'), findsOneWidget);
    expect(find.text('Monthly charges'), findsOneWidget);
    expect(find.text('Total due'), findsOneWidget);
    expect(find.text('Pay landlord'), findsOneWidget);
    expect(find.text('ABA'), findsOneWidget);
    expect(find.text('KHQR'), findsOneWidget);
    expect(find.text('Payment confirmation'), findsOneWidget);
    expect(find.text('Choose payment slip'), findsOneWidget);
    expect(find.text('Upload for confirmation'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Tap "Verify payment" to open payment verification modal
    await tester.tap(find.text('Verify payment'));
    await tester.pumpAndSettle();
    expect(find.text('Payment verification'), findsOneWidget);
    expect(find.text('Reject slip'), findsOneWidget);
    expect(find.text('Approve & Mark Paid'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Tap "+ Invoice" button to open Create new Invoice modal sheet
    await tester.tap(find.text('Invoice').first);
    await tester.pumpAndSettle();

    // Verify Create new Invoice modal fields matching user screenshots
    expect(find.text('Create new'), findsOneWidget);
    expect(find.text('Invoice details'), findsOneWidget);
    expect(find.text('Select the lease and billing period.'), findsOneWidget);
    expect(find.text('Room 204 · Maya Chen'), findsWidgets);
    expect(find.text('Billing month'), findsOneWidget);
    expect(find.text('October'), findsOneWidget);
    expect(find.text('Billing year'), findsOneWidget);
    expect(find.text('Issue date'), findsOneWidget);
    expect(find.text('Due date'), findsWidgets);

    // Verify Monthly charges fields
    expect(find.text('Monthly charges'), findsOneWidget);
    expect(find.text('Room rent'), findsOneWidget);
    expect(find.text('Water'), findsOneWidget);
    expect(find.text('Electricity'), findsOneWidget);
    expect(find.text('Garbage'), findsOneWidget);
    expect(find.text('Motor parking'), findsOneWidget);
    expect(find.text('Bike parking'), findsOneWidget);
    expect(find.text('Car parking'), findsOneWidget);
    expect(find.text('Other charges'), findsOneWidget);

    // Verify Invoice total calculation ($760.00)
    expect(find.text('Invoice total'), findsOneWidget);
    expect(find.text(r'$760.00'), findsOneWidget);

    // Verify Landlord payment account section
    expect(find.text('Landlord payment account'), findsOneWidget);
    expect(find.text('ABA account name'), findsOneWidget);
    expect(find.text('ABA account number'), findsOneWidget);
    expect(find.text('KHQR image'), findsOneWidget);
    expect(find.text('Upload landlord KHQR'), findsOneWidget);
    expect(find.text('Require payment receipt'), findsOneWidget);
    expect(find.text('Save invoice'), findsOneWidget);

    // Tap "Save invoice" to issue the invoice and dismiss sheet
    await tester.tap(find.text('Save invoice'));
    await tester.pumpAndSettle();

    // Go back to Overview tab
    await tester.tap(find.text('Overview'));
    await tester.pumpAndSettle();

    // Tap "Maintenance" on the 2x2 grid to navigate to Maintenance tickets screen
    await tester.tap(find.text('2 open requests'));
    await tester.pumpAndSettle();

    // Verify Maintenance tickets Header matching user screenshot
    expect(find.text('Maintenance management'), findsOneWidget);
    expect(find.text('Maintenance tickets'), findsOneWidget);

    // Verify 3 Stat Cards
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('Resolved'), findsWidgets);

    // Verify Filter Chips
    expect(find.text('All tickets'), findsOneWidget);

    // Verify Maintenance Ticket Cards matching screenshot
    expect(find.text('MT-026 · Room 204'), findsOneWidget);
    expect(find.text('Leaking kitchen tap'), findsOneWidget);
    expect(find.text('OPEN'), findsOneWidget);
    expect(find.text('MEDIUM'), findsOneWidget);
    expect(find.text('Start work'), findsOneWidget);

    expect(find.text('MT-025 · Room 412'), findsOneWidget);
    expect(find.text('Air conditioner not cooling'), findsOneWidget);
    expect(find.text('HIGH'), findsOneWidget);
    expect(find.text('Mark resolved'), findsOneWidget);

    expect(find.text('MT-024 · Room 108'), findsOneWidget);
    expect(find.text('Replace hallway light'), findsOneWidget);
    expect(find.text('LOW'), findsOneWidget);

    // Tap "Start work" on MT-026
    await tester.tap(find.text('Start work'));
    await tester.pumpAndSettle();
    expect(find.text('Mark resolved'), findsWidgets);

    // Tap "Mark resolved" on MT-025
    await tester.tap(find.text('Mark resolved').first);
    await tester.pumpAndSettle();

    // Tap "More" in the bottom navigation bar
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();

    // Verify More Screen matching user screenshot
    expect(find.text('Account & tools'), findsOneWidget);
    expect(find.text('Alex Morgan'), findsOneWidget);
    expect(find.text('Landlord · alex@staylo.app'), findsOneWidget);

    // Verify 5 grouped menu items
    expect(find.text('Lease assignments'), findsOneWidget);
    expect(find.text('Invoice management'), findsOneWidget);
    expect(find.text('Maintenance tickets'), findsWidgets);
    expect(find.text('Rental statistics'), findsOneWidget);
    expect(find.text('Secure logout'), findsOneWidget);

    // Tap "Rental statistics" to verify statistics modal
    await tester.tap(find.text('Rental statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Occupancy Rate'), findsOneWidget);
    expect(find.text('Monthly Revenue'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });
}
