import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teranga_point/modeles/presence.dart';
import 'package:teranga_point/modeles/resultat_scan.dart';
import 'package:teranga_point/pages/page_assiduite.dart';
import 'package:teranga_point/pages/page_historique.dart';
import 'package:teranga_point/pages/page_scan.dart';
import 'package:teranga_point/pages/page_statistiques.dart';

import 'faux_service.dart';

void main() {
  Future<void Function(String)> ouvrirScan(
    WidgetTester tester,
    FauxService s,
  ) async {
    late void Function(String) lire;
    await tester.pumpWidget(
      MaterialApp(
        home: PageScan(
          service: s,
          lecteur: (surCode) {
            lire = surCode;
            return const Text('caméra');
          },
        ),
      ),
    );
    return lire;
  }

  testWidgets('plusieurs lectures du même QR : un seul envoi', (tester) async {
    final s = FauxService();
    final lire = await ouvrirScan(tester, s);
    lire('TP1:x');
    lire('TP1:x');
    await tester.pump();
    lire('TP1:x');
    await tester.pump();
    expect(s.scans, ['TP1:x']);
    expect(find.text('Présence enregistrée à 08:05'), findsOneWidget);
    expect(find.text('caméra'), findsNothing);
  });

  testWidgets('après un échec, on peut scanner à nouveau', (tester) async {
    final s = FauxService()..resultat = ResultatScan.codeExpire;
    final lire = await ouvrirScan(tester, s);
    lire('a');
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Ce QR a expiré. Scannez celui affiché maintenant'),
      findsOneWidget,
    );
    await tester.tap(find.text('Scanner à nouveau'));
    await tester.pump();
    s.erreur = FauxService.coupure;
    lire('b');
    await tester.pump();
    await tester.pump();
    expect(s.scans, ['a', 'b']);
    expect(find.text('Pas de connexion Internet. Réessayez.'), findsOneWidget);
  });

  testWidgets('réseau bloqué : message au bout de 15 s', (tester) async {
    final s = FauxService()..attente = Completer<void>().future;
    final lire = await ouvrirScan(tester, s);
    lire('a');
    await tester.pump(const Duration(seconds: 16));
    await tester.pump();
    expect(find.text('Pas de connexion Internet. Réessayez.'), findsOneWidget);
  });

  testWidgets('hors Android : pas de caméra', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await tester.pumpWidget(
      MaterialApp(home: PageScan(service: FauxService())),
    );
    expect(find.text('Utilisez votre téléphone pour scanner'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  LigneHistorique ligne(bool present, {bool ouvert = false, String? matiere}) =>
      LigneHistorique(
        presence: unePresence('e1', present),
        cours: unCours(
          id: matiere ?? 'k',
          ouvert: ouvert,
          matiere: matiere ?? 'Réseaux',
        ),
        nomComplet: 'Awa Diop',
        matricule: 'M1',
        classe: 'INGC2',
      );

  testWidgets('assiduité : taux sans le cours ouvert', (tester) async {
    final s = FauxService()
      ..lignes = [
        ligne(false, ouvert: true),
        ligne(true),
        ligne(true),
        ligne(true),
        ligne(false),
      ];
    await tester.pumpWidget(MaterialApp(home: PageAssiduite(service: s)));
    await tester.pumpAndSettle();
    expect(find.textContaining('75 %'), findsOneWidget);
    expect(find.text('3 présences\n1 absence'), findsOneWidget);
    expect(find.text('En cours'), findsOneWidget);
  });

  testWidgets('assiduité vide', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: PageAssiduite(service: FauxService())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aucun cours pour le moment.'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('historique : deux cours du même jour distincts', (tester) async {
    final s = FauxService()
      ..lignes = [ligne(true, matiere: 'Algo'), ligne(false, matiere: 'BD')];
    await tester.pumpWidget(MaterialApp(home: PageHistorique(service: s)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Algo'), findsOneWidget);
    expect(find.textContaining('BD'), findsOneWidget);
    expect(find.text('50 %'), findsOneWidget);
  });

  testWidgets('erreurs réseau lisibles partout', (tester) async {
    final s = FauxService()..erreur = FauxService.coupure;
    for (final page in <Widget>[
      PageHistorique(service: s),
      PageStatistiques(service: s),
      PageAssiduite(service: s),
    ]) {
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
      await tester.pumpAndSettle();
      expect(
        find.text('Pas de connexion Internet. Réessayez.'),
        findsOneWidget,
        reason: '${page.runtimeType}',
      );
      expect(find.textContaining('Exception'), findsNothing);
    }
  });

  testWidgets('statistiques : cours ouvert exclu du jour', (tester) async {
    final s = FauxService()..lignes = [ligne(true), ligne(false, ouvert: true)];
    await tester.pumpWidget(MaterialApp(home: PageStatistiques(service: s)));
    await tester.pumpAndSettle();
    expect(find.text('100 %'), findsOneWidget);
  });
}
