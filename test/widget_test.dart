import 'package:flutter_test/flutter_test.dart';
import 'package:shuffle_alarm/main.dart';

void main() {
  testWidgets('ShuffleAlarmApp renders title', (WidgetTester tester) async {
    await tester.pumpWidget(const ShuffleAlarmApp());
    expect(find.text('Shuffle Alarm'), findsOneWidget);
  });
}
