import 'package:flutter_test/flutter_test.dart';
import 'package:teranga_point/models/classe.dart';
import 'package:teranga_point/models/etudiant.dart';
import 'package:teranga_point/services/storage_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Etudiant etudiant(
  String id,
  String nom,
  String matricule, {
  String classeId = 'c1',
}) {
  return Etudiant(
    id: id,
    nom: nom,
    prenom: 'Awa',
    matricule: matricule,
    classeId: classeId,
  );
}

void main() {
  final service = ServiceBaseDonnees();

  setUpAll(() async {
    // Les tests tournent sur le PC, pas sur Android : on utilise donc la
    // version « ordinateur » de SQLite, avec une base neuve.
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await deleteDatabase(ServiceBaseDonnees.nomFichier);
    await service.ajouterClasse(const Classe(id: 'c2', nom: 'INGC2'));
    await service.ajouterClasse(const Classe(id: 'c1', nom: 'INGC1'));
  });

  // Chaque test commence sans étudiant.
  setUp(() async {
    for (final e in await service.chargerEtudiants()) {
      await service.supprimerEtudiant(e.id);
    }
  });

  test('les classes sont triées et sans doublon', () async {
    final noms = (await service.chargerClasses()).map((c) => c.nom).toList();
    expect(noms, ['INGC1', 'INGC2']);
    await expectLater(
      service.ajouterClasse(const Classe(id: 'c3', nom: 'ingc1')),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('ajouter, modifier, changer de classe, supprimer', () async {
    await service.enregistrerEtudiant(etudiant('e1', 'Diop', 'M001'));
    expect((await service.etudiantsDeLaClasse('c1')).single.nom, 'Diop');

    await service.enregistrerEtudiant(
      etudiant('e1', 'Ndiaye', 'M001', classeId: 'c2'),
    );
    expect(await service.etudiantsDeLaClasse('c1'), isEmpty);
    expect((await service.etudiantsDeLaClasse('c2')).single.nom, 'Ndiaye');

    await service.supprimerEtudiant('e1');
    expect(await service.chargerEtudiants(), isEmpty);
  });

  test('un matricule déjà pris est refusé sans rien écraser', () async {
    await service.enregistrerEtudiant(etudiant('e1', 'Diop', 'M001'));
    await expectLater(
      service.enregistrerEtudiant(etudiant('e2', 'Fall', 'm001')),
      throwsA(isA<DatabaseException>()),
    );
    expect((await service.chargerEtudiants()).single.nom, 'Diop');
  });

  test('un étudiant doit appartenir à une classe qui existe', () async {
    await expectLater(
      service.enregistrerEtudiant(
        etudiant('e1', 'Diop', 'M001', classeId: 'inconnue'),
      ),
      throwsA(isA<DatabaseException>()),
    );
  });
}
