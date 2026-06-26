import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icedblacktea/main.dart';

void main() {
  testWidgets('shows the iced black tea bottle', (WidgetTester tester) async {
    await tester.pumpWidget(
      const IcedBlackTeaApp(
        home: TeaBottlePage(enableMotion: false, enableAudio: false),
      ),
    );

    expect(find.byType(TeaBottlePage), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/images/icedblacktea.png')),
      findsOneWidget,
    );
  });
}
