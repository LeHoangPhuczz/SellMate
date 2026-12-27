import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/screens/welcome_screen.dart';
import 'package:mobile_app/theme/app_theme.dart';

void main() {
  testWidgets('SellMate WelcomeScreen renders title and actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const WelcomeScreen()),
    );

    expect(find.text('SellMate'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Tạo tài khoản mới'), findsOneWidget);
  });
}
