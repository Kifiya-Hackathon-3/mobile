import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_app/app/app.dart';
import 'package:my_app/features/main/main_app_screen.dart';

void main() {
  testWidgets('Splash carousel: first page and horizontal swipe', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.byType(PageView), findsOneWidget);
    expect(find.bySemanticsLabel('Ahadu'), findsOneWidget);
    expect(
      find.textContaining('One-Click Identity Wallet'),
      findsOneWidget,
    );

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1200);
    await tester.pumpAndSettle();

    expect(find.text('Identity Vault'), findsOneWidget);
    expect(
      find.textContaining('Tamper-proof storage for passports'),
      findsOneWidget,
    );

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1200);
    await tester.pumpAndSettle();

    expect(find.text('Biometric Lock'), findsOneWidget);
    expect(
      find.textContaining('Protected by your device'),
      findsOneWidget,
    );

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1200);
    await tester.pumpAndSettle();

    expect(find.text('Selective Disclosure'), findsOneWidget);
    expect(
      find.textContaining('Share only what is necessary'),
      findsOneWidget,
    );

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text('Your data lives with you'), findsOneWidget);
    expect(
      find.textContaining('Ahadu never stores your personal data'),
      findsOneWidget,
    );

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text('Ready when you are'), findsOneWidget);
    expect(
      find.textContaining('Open your wallet and take control'),
      findsOneWidget,
    );
    expect(find.text('Join Ahadu'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);

    await tester.tap(find.text('Join Ahadu'));
    await tester.pumpAndSettle();

    expect(find.text('Join Ahadu'), findsWidgets);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit biometrics'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit liveness check'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('onboarding_password')),
      'SecurePass1',
    );
    await tester.tap(find.text('Submit password'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('onboarding_phone')),
      '+251911234567',
    );
    await tester.enterText(
      find.byKey(const ValueKey('onboarding_otp')),
      '123456',
    );
    await tester.tap(find.text('Verify phone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enter Ahadu'));
    await tester.pumpAndSettle();

    expect(find.byType(MainAppScreen), findsOneWidget);
    expect(find.text('Vault'), findsWidgets);
    expect(find.text('Activity'), findsWidgets);
    expect(find.text('Profile'), findsWidgets);
    expect(find.byTooltip('Profile'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Preferences'));
    await tester.pumpAndSettle();

    expect(find.text('APPEARANCE'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
    expect(find.byType(SegmentedButton<ThemeMode>), findsOneWidget);
  });
}
