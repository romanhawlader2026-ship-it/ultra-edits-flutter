import 'package:flutter_test/flutter_test.dart';
import 'package:ultra_edits/main.dart';

void main() {
  testWidgets('Ultra Edits app renders the editor screen', (tester) async {
    await tester.pumpWidget(const UltraEditsApp());

    expect(find.text('Ultra Edits'), findsWidgets);
    expect(find.text('+ Add Media'), findsOneWidget);
    expect(find.byTooltip('Undo'), findsOneWidget);
  });
}
