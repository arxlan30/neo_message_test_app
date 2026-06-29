import 'package:flutter_test/flutter_test.dart';
import 'package:macos_modem/main.dart';

void main() {
  testWidgets('Modem app smoke test', (tester) async {
    await tester.pumpWidget(const MacosModemApp());
    expect(find.text('Neo macOS Modem'), findsOneWidget);
  });
}
