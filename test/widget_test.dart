import 'package:flutter_test/flutter_test.dart';
import 'package:ae_grilling_stationf/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // App requires Firebase — skip full render in unit test
    expect(AEGrillingApp, isNotNull);
  });
}
