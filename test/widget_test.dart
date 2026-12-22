import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:waqt_pora/main.dart';

void main() {
  testWidgets('WaqtPoraApp renders and navigates across all tabs',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const WaqtPoraApp(skipPlatformInit: true));
    await tester.pumpAndSettle();

    // Today dashboard loaded
    expect(find.text('আজকের সময়সূচি'), findsOneWidget);
    expect(find.text('আজকের নামাজ'), findsOneWidget);

    // Navigate to Scan tab
    await tester.tap(find.text('স্ক্যান').last);
    await tester.pumpAndSettle();
    expect(find.text('১০০% অফলাইন OCR • কোনো API নেই'), findsOneWidget);

    // Navigate to Alarms tab
    await tester.tap(find.text('এলার্ম'));
    await tester.pumpAndSettle();
    expect(find.text('শুধু নামাজ'), findsOneWidget);

    // Navigate to Routine tab
    await tester.tap(find.text('রুটিন'));
    await tester.pumpAndSettle();
    expect(find.text('সাপ্তাহিক পড়ার রুটিন'), findsOneWidget);

    // Navigate to Settings tab
    await tester.tap(find.text('সেটিংস'));
    await tester.pumpAndSettle();
    expect(find.text('অফলাইন নামাজের সময় গণনা'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('ওপেন-সোর্স প্রতিশ্রুতি (Zero API)'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('ওপেন-সোর্স প্রতিশ্রুতি (Zero API)'), findsOneWidget);
  });
}
