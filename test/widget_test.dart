import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teranga_point/modeles/presence.dart';
import 'package:teranga_point/pages/page_accueil.dart';

void main() {
  testWidgets('l\'accueil affiche les cinq entrées', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PageAccueil()));

    for (final libelle in [
      'Étudiants',
      'Classes',
      'Pointage',
      'Historique',
      'Statistiques',
    ]) {
      expect(find.text(libelle), findsOneWidget);
    }
  });

  test('une présence garde ses valeurs au format de l\'API', () {
    const presence = Presence(
      id: 'e1_2026-12-29',
      etudiantId: 'e1',
      classeId: 'c1',
      datePointage: '2026-12-29',
      estPresent: true,
      coursId: 'k1',
    );
    expect(Presence.fromMap(presence.toMap()).estPresent, isTrue);
  });
}
