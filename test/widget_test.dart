import 'package:flutter_test/flutter_test.dart';
import 'package:test_fullscreen_bug_nativeapi/main.dart';

void main() {
  testWidgets('app builds', (tester) async {
    await tester.pumpWidget(const FullscreenBugReproApp());
    expect(find.textContaining('nativeapi fullscreen repro'), findsOneWidget);
  });
}
