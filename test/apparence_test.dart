import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teranga_point/modeles/classe.dart';
import 'package:teranga_point/modeles/presence.dart';
import 'package:teranga_point/modeles/profil.dart';
import 'package:teranga_point/pages/page_accueil.dart';
import 'package:teranga_point/pages/page_accueil_etudiant.dart';
import 'package:teranga_point/pages/page_assiduite.dart';
import 'package:teranga_point/pages/page_classes.dart';
import 'package:teranga_point/pages/page_connexion.dart';
import 'package:teranga_point/pages/page_cours.dart';
import 'package:teranga_point/pages/page_etudiants.dart';
import 'package:teranga_point/pages/page_historique.dart';
import 'package:teranga_point/pages/page_pointage.dart';
import 'package:teranga_point/pages/page_scan.dart';
import 'package:teranga_point/pages/page_statistiques.dart';
import 'package:teranga_point/services/choix_theme.dart';
import 'package:teranga_point/theme.dart';

import 'faux_service.dart';

const _noms = ['Awa', 'Mamadou', 'Fatou', 'Cheikh', 'Aminata'];

FauxService serviceRempli() {
  final s = FauxService()
    ..cours = unCours(ilYA: 12)
    ..etudiants = [for (final n in _noms) unEtudiant(n, n)]
    ..presences = {for (final n in _noms) n: unePresence(n, n.length < 6)}
    ..stats = [
      for (final (i, n) in _noms.indexed)
        StatEtudiant(
          nomComplet: '$n Diop',
          matricule: 'M-$n',
          presents: 4 - i,
          absents: i,
        ),
    ];
  s.lignes = [
    for (final m in ['Base de données', 'Réseaux'])
      for (final n in _noms)
        LigneHistorique(
          presence: unePresence(n, n.length < 7),
          cours: unCours(id: m, ouvert: false, matiere: m),
          nomComplet: '$n Diop',
          matricule: 'M-$n',
          classe: 'INGC2',
        ),
  ];
  return s;
}

/// Tous les écrans, remplis.
Map<String, Widget> ecrans(FauxService s) => {
  'connexion': PageConnexion(
    service: s,
    surConnecte: () {},
    message: 'E-mail ou mot de passe incorrect.',
  ),
  'accueil_etudiant': PageAccueilEtudiant(
    profil: const Profil(role: Role.etudiant, prenom: 'Fatou'),
    service: s,
  ),
  'scan': PageScan(service: s, lecteur: (_) => const SizedBox()),
  'assiduite': PageAssiduite(service: s),
  'accueil': PageAccueil(service: s),
  'pointage': PagePointage(service: s),
  'cours': PageCours(
    cours: s.cours!,
    classe: const Classe(id: 'c1', nom: 'INGC2'),
    service: s,
  ),
  'classes': PageClasses(service: s),
  'etudiants': PageEtudiants(service: s),
  'historique': PageHistorique(service: s),
  'statistiques': PageStatistiques(service: s),
};

void main() {
  for (final luminosite in Brightness.values) {
    for (final nom in ecrans(serviceRempli()).keys) {
      testWidgets('petit écran, texte agrandi, ${luminosite.name} : $nom', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          MaterialApp(
            theme: themeTeranga(luminosite),
            home: ecrans(serviceRempli())[nom],
          ),
        );
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }

    test('textes lisibles, thème ${luminosite.name}', () {
      final p = Palette.pour(luminosite);
      for (final (texte, fond) in [
        for (final fond in [p.fond, p.surface])
          for (final texte in [p.encre, p.gris, p.accent, p.rouge])
            (texte, fond),
        (p.surAccent, p.accent),
        (p.surVertPale, p.vertPale),
        (p.rouge, p.rougePale),
        (p.ambre, p.ambrePale),
      ]) {
        final a = texte.computeLuminance(), b = fond.computeLuminance();
        final contraste = (max(a, b) + 0.05) / (min(a, b) + 0.05);
        expect(contraste, greaterThanOrEqualTo(4.5), reason: '$texte / $fond');
      }
    });
  }

  testWidgets('le thème choisi s\'applique et reste enregistré', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => choixTheme.value = ThemeMode.system);
    await tester.pumpWidget(
      ValueListenableBuilder(
        valueListenable: choixTheme,
        builder: (context, mode, _) => MaterialApp(
          theme: themeTeranga(),
          darkTheme: themeTeranga(Brightness.dark),
          themeMode: mode,
          home: PageAccueil(service: serviceRempli()),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Changer le thème'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sombre'));
    await tester.pumpAndSettle();
    final contexte = tester.element(find.text('Pointage'));
    expect(Theme.of(contexte).brightness, Brightness.dark);
    // Le texte posé sur la tuile jaune reste foncé.
    expect(DefaultTextStyle.of(contexte).style.color, Couleurs.encre);

    final relu = ChoixTheme();
    await relu.charger();
    expect(relu.value, ThemeMode.dark);
  });

  testWidgets('scan réussi : lien vers l\'assiduité', (tester) async {
    late void Function(String) lire;
    await tester.pumpWidget(
      MaterialApp(
        theme: themeTeranga(),
        home: PageScan(
          service: serviceRempli(),
          lecteur: (surCode) {
            lire = surCode;
            return const SizedBox();
          },
        ),
      ),
    );
    lire('TP1:x');
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Voir mon assiduité'));
    await tester.pumpAndSettle();
    expect(find.byType(PageAssiduite), findsOneWidget);
  });

  testWidgets('fiche étudiant : modifier puis enregistrer', (tester) async {
    final s = FauxService()..etudiants = [unEtudiant('e1', 'Awa')];
    await tester.pumpWidget(
      MaterialApp(
        theme: themeTeranga(),
        home: PageEtudiants(service: s),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Modifier'));
    await tester.pumpAndSettle();
    expect(find.text('Modifier l\'étudiant'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Champ obligatoire'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Aïssatou');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(s.etudiants.single.prenom, 'Aïssatou');
    expect(find.text('Aïssatou Diop'), findsOneWidget);
  });
}
