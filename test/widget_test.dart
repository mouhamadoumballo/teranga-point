import 'package:flutter_test/flutter_test.dart';
import 'package:teranga_point/main.dart';

void main() {
  testWidgets('Verification de la page d accueil', (tester) async {
    await tester.pumpWidget(const MonApplication());

    expect(
      find.text('Bienvenue sur TerangaPoint'),
      findsOneWidget,
    );
  });
}