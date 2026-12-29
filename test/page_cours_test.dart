import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:teranga_point/modeles/classe.dart';
import 'package:teranga_point/pages/page_cours.dart';
import 'package:teranga_point/pages/page_pointage.dart';

import 'faux_service.dart';

void main() {
  FauxService service({bool ouvert = true}) => FauxService()
    ..cours = unCours(ouvert: ouvert)
    ..etudiants = [unEtudiant('e1', 'Awa'), unEtudiant('e2', 'Modou')]
    ..presences = {
      'e1': unePresence('e1', true),
      'e2': unePresence('e2', false),
    };

  Future<void> ouvrir(WidgetTester tester, FauxService s) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Horloge qui avance avec « pump ».
    final reel = DateTime.now();
    final depart = tester.binding.clock.now();
    await tester.pumpWidget(
      MaterialApp(
        home: PageCours(
          cours: s.cours!,
          classe: const Classe(id: 'c1', nom: 'INGC2'),
          service: s,
          maintenant: () =>
              reel.add(tester.binding.clock.now().difference(depart)),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Finder interrupteur(int i) => find.byType(Switch).at(i);

  testWidgets('le QR est renouvelé quand il expire', (tester) async {
    final s = service()..secondes = 5;
    await ouvrir(tester, s);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Change dans 5 s'), findsOneWidget);
    expect(s.appelsQr, 1);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
    expect(s.appelsQr, 2);
    expect(find.byType(QrImageView), findsOneWidget);
  });

  testWidgets('réseau coupé : QR masqué, puis nouvel essai', (tester) async {
    final s = service()..secondes = 2;
    await ouvrir(tester, s);
    s.erreur = FauxService.coupure;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Pas de connexion Internet. Réessayez.'), findsOneWidget);
    s.erreur = null;
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
    expect(find.byType(QrImageView), findsOneWidget);
  });

  testWidgets('l\'actualisation garde les corrections en attente', (
    tester,
  ) async {
    final s = service();
    await ouvrir(tester, s);
    expect(find.text('1 présent / 2'), findsOneWidget);
    await tester.tap(interrupteur(0)); // Awa passe absente
    s.presences['e2'] = unePresence('e2', true); // Modou scanne
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
    expect(tester.widget<Switch>(interrupteur(0)).value, isFalse);
    expect(tester.widget<Switch>(interrupteur(1)).value, isTrue);

    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    await tester.pump();
    expect(s.corrigees.map((p) => (p.etudiantId, p.estPresent)), [
      ('e1', false),
    ]);
  });

  testWidgets('tout marquer présent ne touche que les absents', (tester) async {
    final s = service();
    await ouvrir(tester, s);
    await tester.tap(find.text('Tout marquer présent'));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    await tester.pump();
    expect(s.corrigees.map((p) => (p.etudiantId, p.estPresent)), [
      ('e2', true),
    ]);
  });

  testWidgets('classe sans étudiant', (tester) async {
    await ouvrir(tester, FauxService()..cours = unCours());
    expect(find.text('0 présent / 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cours terminé : corrigeable, sans QR', (tester) async {
    final s = service(ouvert: false);
    await ouvrir(tester, s);
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Terminer'), findsNothing);
    expect(s.appelsQr, 0);
    await tester.tap(interrupteur(1));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    expect(s.corrigees.single.etudiantId, 'e2');
  });

  testWidgets('terminer demande confirmation et garde les corrections', (
    tester,
  ) async {
    final s = service();
    await ouvrir(tester, s);
    await tester.tap(interrupteur(1));
    await tester.pump();
    await tester.tap(find.text('Terminer'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(s.terminaisons, 0);
    await tester.tap(find.text('Terminer le cours'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(s.corrigees.single.etudiantId, 'e2');
    expect(s.terminaisons, 1);
    expect(find.byType(QrImageView), findsNothing);
  });

  testWidgets('annuler demande confirmation', (tester) async {
    final s = service();
    await ouvrir(tester, s);
    await tester.tap(find.byTooltip('Annuler ce cours'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(s.annulations, 0);
    await tester.tap(find.text('Supprimer le cours'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(s.annulations, 1);
  });

  testWidgets('page fermée : plus aucun appel', (tester) async {
    final s = service()..secondes = 1;
    await ouvrir(tester, s);
    final appels = s.appelsQr;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    expect(s.appelsQr, appels);
  });

  testWidgets('pointage : choisir la classe puis ouvrir un cours', (
    tester,
  ) async {
    final s = FauxService()..etudiants = [unEtudiant('e1', 'Awa')];
    await tester.pumpWidget(MaterialApp(home: PagePointage(service: s)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choisir une classe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INGC2').last);
    await tester.pumpAndSettle();
    expect(find.text('Aucun cours aujourd\'hui.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Algo');
    await tester.tap(find.text('Ouvrir le pointage'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(s.cours!.matiere, 'Algo');
    expect(find.byType(PageCours), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  Future<void> secondes(WidgetTester tester, int n) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
  }

  testWidgets('au réveil de l\'appareil, un QR périmé est caché', (
    tester,
  ) async {
    final s = service();
    var maintenant = DateTime.now();
    await tester.pumpWidget(
      MaterialApp(
        home: PageCours(
          cours: s.cours!,
          classe: const Classe(id: 'c1', nom: 'INGC2'),
          service: s,
          maintenant: () => maintenant,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(QrImageView), findsOneWidget);
    maintenant = maintenant.add(const Duration(minutes: 1));
    s.erreur = FauxService.coupure;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byType(QrImageView), findsNothing);
  });

  testWidgets('une lecture en retard n\'annule pas la correction', (
    tester,
  ) async {
    final s = service();
    await ouvrir(tester, s);
    final lente = Completer<void>();
    s.attente = lente.future;
    await secondes(tester, 10);
    s.attente = null;
    await tester.tap(interrupteur(1));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    await tester.pump();
    lente.complete();
    await tester.pump();
    await tester.pump();
    expect(tester.widget<Switch>(interrupteur(1)).value, isTrue);
  });

  testWidgets('enregistré puis réseau coupé : la correction reste', (
    tester,
  ) async {
    final s = service();
    await ouvrir(tester, s);
    await tester.tap(interrupteur(1));
    await tester.pump();
    s.erreurLecture = FauxService.coupure;
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    await tester.pump();
    expect(s.corrigees, hasLength(1));
    expect(tester.widget<Switch>(interrupteur(1)).value, isTrue);
  });

  testWidgets('une correction garde la date fixée par la base', (tester) async {
    final s = service();
    s.presences['e2'] = unePresence('e2', false, date: '2020-01-02');
    await ouvrir(tester, s);
    await tester.tap(interrupteur(1));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    expect(s.corrigees.single.datePointage, '2020-01-02');
  });

  Future<void> ouvrirDepuisPointage(WidgetTester tester, FauxService s) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: PagePointage(service: s)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choisir une classe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INGC2').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reprendre le pointage en cours'));
    await secondes(tester, 2);
    await tester.tap(interrupteur(1));
    await tester.pump();
  }

  testWidgets('annuler avec des corrections : retour direct', (tester) async {
    final s = service();
    await ouvrirDepuisPointage(tester, s);
    await tester.tap(find.byTooltip('Annuler ce cours'));
    await secondes(tester, 1);
    await tester.tap(find.text('Supprimer le cours'));
    await secondes(tester, 4);
    expect(find.text('Quitter sans enregistrer ?'), findsNothing);
    expect(find.byType(PageCours), findsNothing);
    expect(find.text('Aucun cours aujourd\'hui.'), findsOneWidget);
  });

  testWidgets('cours annulé par un collègue, dialogue ouvert', (tester) async {
    final s = service();
    await ouvrirDepuisPointage(tester, s);
    await tester.tap(find.text('Terminer'));
    await secondes(tester, 2);
    expect(find.byType(AlertDialog), findsOneWidget);
    s.cours = null;
    await secondes(tester, 12);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(PageCours), findsNothing);
    expect(find.byType(PagePointage), findsOneWidget);
  });
}
