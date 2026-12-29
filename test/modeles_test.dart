import 'package:flutter_test/flutter_test.dart';
import 'package:teranga_point/modeles/cours.dart';
import 'package:teranga_point/modeles/etudiant.dart';
import 'package:teranga_point/modeles/presence.dart';
import 'package:teranga_point/modeles/profil.dart';
import 'package:teranga_point/modeles/resultat_scan.dart';
import 'package:teranga_point/services/service_base_donnees.dart';

void main() {
  final debut = DateTime(2026, 12, 29, 8);
  Cours cours({DateTime? fin, String? matiere}) =>
      Cours(id: 'k', classeId: 'c1', matiere: matiere, debut: debut, fin: fin);

  test('un cours reste ouvert 4 h au plus', () {
    final c = cours();
    expect(
      c.estOuvert(debut.add(const Duration(hours: 3, minutes: 59))),
      isTrue,
    );
    expect(c.estOuvert(debut.add(const Duration(hours: 4))), isFalse);
    expect(cours(fin: debut).estOuvert(debut), isFalse);
  });

  test('titre et heure du cours', () {
    expect(cours().titre, 'Cours du jour');
    expect(cours(matiere: 'Réseaux').titre, 'Réseaux');
    expect(cours().heure, '08:00');
    // Pointage repris de l'ancienne version : l'heure est inconnue.
    expect(cours(fin: debut).heure, '');
  });

  test('résultats du scan renvoyés par la base', () {
    const attendus = {
      'ok': ResultatScan.ok,
      'deja_present': ResultatScan.dejaPresent,
      'code_expire': ResultatScan.codeExpire,
      'cours_ferme': ResultatScan.coursFerme,
      'mauvaise_classe': ResultatScan.mauvaiseClasse,
      'corrige_par_prof': ResultatScan.corrigeParProf,
      'qr_invalide': ResultatScan.qrInvalide,
      'autre chose': ResultatScan.qrInvalide,
    };
    attendus.forEach((code, attendu) {
      expect(ResultatScan.depuis(code), attendu, reason: code);
    });
  });

  test('messages du scan', () {
    String m(ResultatScan r) => messageScan(r, DateTime(2026, 1, 1, 8, 5));
    expect(m(ResultatScan.ok), 'Présence enregistrée à 08:05');
    expect(m(ResultatScan.dejaPresent), 'Vous êtes déjà pointé pour ce cours');
    expect(
      m(ResultatScan.codeExpire),
      'Ce QR a expiré. Scannez celui affiché maintenant',
    );
    expect(m(ResultatScan.coursFerme), 'Le pointage de ce cours est terminé');
    expect(
      m(ResultatScan.mauvaiseClasse),
      'Ce cours n\'est pas celui de votre classe',
    );
    expect(
      m(ResultatScan.corrigeParProf),
      'Votre présence a été fixée par le professeur. Adressez-vous à lui',
    );
    expect(m(ResultatScan.qrInvalide), 'Ce QR n\'est pas un QR TerangaPoint');
  });

  test('l\'e-mail de l\'étudiant est nettoyé', () {
    Etudiant e(String? email) => Etudiant(
      id: 'e',
      nom: 'n',
      prenom: 'p',
      matricule: 'm',
      classeId: 'c',
      email: email,
    );
    expect(e(' Awa@Example.com ').toMap()['email'], 'awa@example.com');
    expect(e('  ').toMap()['email'], isNull);
    expect(e(null).toMap()['email'], isNull);
  });

  test('une correction n\'envoie jamais l\'heure d\'arrivée', () {
    final p = Presence(
      id: 'i',
      etudiantId: 'e',
      classeId: 'c',
      datePointage: '2026-12-29',
      estPresent: true,
      coursId: 'k',
      heureArrivee: debut,
    );
    expect(p.toMap().containsKey('heureArrivee'), isFalse);
    expect(p.toMap()['coursId'], 'k');
  });

  test('profil', () {
    expect(Profil.fromMap({'role': 'enseignant'}).role, Role.enseignant);
    expect(Profil.fromMap({'role': 'inattendu'}).role, Role.aucun);
    final p = Profil.fromMap({
      'role': 'etudiant',
      'etudiantId': 'e1',
      'prenom': 'Awa',
      'nom': 'Diop',
      'classeId': 'c1',
    });
    expect((p.role, p.etudiantId, p.prenom), (Role.etudiant, 'e1', 'Awa'));
  });

  test('chargement par pages de 1000', () async {
    for (final (total, appels) in [(0, 1), (1000, 2), (2300, 3)]) {
      var n = 0;
      final lignes = await ServiceBaseDonnees.toutesLesPages<int>((d, f) async {
        n++;
        return [for (var i = d; i <= f && i < total; i++) i];
      });
      expect((lignes.length, lignes.toSet().length, n), (total, total, appels));
    }
  });

  test('bilan : les cours ouverts ne comptent pas', () {
    LigneHistorique ligne(bool present, {bool ouvert = false}) =>
        LigneHistorique(
          presence: Presence(
            id: 'i',
            etudiantId: 'e',
            classeId: 'c',
            datePointage: '2026-12-29',
            estPresent: present,
            coursId: 'k',
          ),
          cours: cours(fin: ouvert ? null : debut),
          nomComplet: '',
          matricule: '',
          classe: '',
        );
    final b = Bilan.de([
      ligne(true),
      ligne(true),
      ligne(true),
      ligne(false),
      ligne(false, ouvert: true),
    ], debut.add(const Duration(hours: 1)));
    expect((b.presents, b.absents, b.pourcentage), (3, 1, '75 %'));
    expect(Bilan.de([], debut).pourcentage, '—');
  });

  test('date en français', () {
    expect(dateLongue(DateTime(2026, 12, 29)), 'Mardi 29 décembre 2026');
    expect(dateLongue(DateTime(2026, 2)), 'Dimanche 1er février 2026');
  });
}
