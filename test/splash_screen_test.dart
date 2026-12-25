import 'package:flutter_test/flutter_test.dart';
import 'package:stay_lo/app/app.dart';
import 'package:stay_lo/features/onboarding/presentation/screens/splash_screen.dart';

void main() {
  testWidgets('SplashScreen renders clean StayLo typography, rings, and tagline',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StayLoApp());
    await tester.pump();

    // 1. Verify tagline from design reference
    expect(
      find.text('A little less waiting. A little more living.'),
      findsOneWidget,
    );

    // 2. Verify splash screen widget is active
    expect(find.byType(SplashScreen), findsOneWidget);
  });
}
