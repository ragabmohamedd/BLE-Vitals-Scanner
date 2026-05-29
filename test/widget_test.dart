import 'package:ble_scanner/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App loads scan screen', (WidgetTester tester) async {
    await tester.pumpWidget(const BleApp());
    await tester.pumpAndSettle();

    expect(find.text('BLE Vitals Scanner'), findsOneWidget);
    expect(find.text('Start scan'), findsOneWidget);
  });
}
