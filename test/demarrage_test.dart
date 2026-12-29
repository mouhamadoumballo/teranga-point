import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teranga_point/modeles/profil.dart';
import 'package:teranga_point/pages/page_demarrage.dart';

import 'faux_service.dart';

void main() {
  Future<void> ouvrir(WidgetTester tester, FauxService service) async {
    await tester.pumpWidget(MaterialApp(home: PageDemarrage(service: service)));
    await tester.pumpAndSettle();
  }

  testWidgets('sans session : connexion', (tester) async {
    await ouvrir(tester, FauxService()..connecte = false);
    expect(find.text('Se connecter'), findsOneWidget);
  });

  testWidgets('enseignant : accueil complet', (tester) async {
    await ouvrir(tester, FauxService());
    expect(find.text('Étudiants'), findsOneWidget);
    expect(find.text('Pointage'), findsOneWidget);
  });

  testWidgets('étudiant : deux actions seulement', (tester) async {
    await ouvrir(
      tester,
      FauxService()..profil = const Profil(role: Role.etudiant, prenom: 'Awa'),
    );
    expect(find.text('Bonjour Awa'), findsOneWidget);
    expect(find.text('Scanner le QR'), findsOneWidget);
    expect(find.text('Mon assiduité'), findsOneWidget);
    expect(find.text('Étudiants'), findsNothing);
  });

  testWidgets('compte sans rôle : déconnecté avec un message', (tester) async {
    final service = FauxService()..profil = const Profil(role: Role.aucun);
    await ouvrir(tester, service);
    expect(
      find.text('Ce compte n\'est relié à aucun étudiant ni enseignant.'),
      findsOneWidget,
    );
    expect(find.text('Se connecter'), findsOneWidget);
    expect(service.deconnexions, 1);
  });

  testWidgets('hors réseau : réessayer, jamais un accueil', (tester) async {
    final service = FauxService()..erreur = FauxService.coupure;
    await ouvrir(tester, service);
    expect(find.text('Pas de connexion Internet. Réessayez.'), findsOneWidget);
    expect(find.text('Pointage'), findsNothing);
    service.erreur = null;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Pointage'), findsOneWidget);
  });

  testWidgets('connexion puis déconnexion', (tester) async {
    final service = FauxService()..connecte = false;
    await ouvrir(tester, service);
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text('Pointage'), findsOneWidget);
    await tester.tap(find.byTooltip('Se déconnecter'));
    await tester.pumpAndSettle();
    expect(find.text('Se connecter'), findsOneWidget);
    expect(service.deconnexions, 1);
  });
}
