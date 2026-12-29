import 'package:sqflite/sqflite.dart';

import '../models/classe.dart';
import '../models/etudiant.dart';


class ServiceBaseDonnees {
  static const nomFichier = 'smartpoint.db';

  // Une seule connexion, partagée par toute l'application.
  static Future<Database>? _connexion;

  Future<Database> get _base => _connexion ??= _ouvrir();

  static Future<Database> _ouvrir() {
    return openDatabase(
      nomFichier,
      version: 1,
      // SQLite ne vérifie les clés étrangères que si on le lui demande.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      // Appelé une seule fois : quand le fichier n'existe pas encore.
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE classes (
            id TEXT PRIMARY KEY,
            nom TEXT NOT NULL UNIQUE COLLATE NOCASE
          )
        ''');
        await db.execute('''
          CREATE TABLE etudiants (
            id TEXT PRIMARY KEY,
            nom TEXT NOT NULL,
            prenom TEXT NOT NULL,
            matricule TEXT NOT NULL UNIQUE COLLATE NOCASE,
            classeId TEXT NOT NULL,
            FOREIGN KEY (classeId) REFERENCES classes (id)
          )
        ''');
        // Membre 3 : ajouter ici la table des présences.
      },
    );
  }

  // ---------- Classes ----------

  Future<List<Classe>> chargerClasses() async {
    final db = await _base;
    final lignes = await db.query('classes', orderBy: 'nom COLLATE NOCASE');
    return lignes.map(Classe.fromMap).toList();
  }

  Future<void> ajouterClasse(Classe classe) async {
    final db = await _base;
    await db.insert('classes', classe.toMap());
  }

  // ---------- Étudiants ----------

  /// Tous les étudiants
  Future<List<Etudiant>> chargerEtudiants() async {
    final db = await _base;
    final lignes = await db.query(
      'etudiants',
      orderBy: 'nom COLLATE NOCASE, prenom COLLATE NOCASE',
    );
    return lignes.map(Etudiant.fromMap).toList();
  }

  /// Les étudiants d'une seule classe 
  Future<List<Etudiant>> etudiantsDeLaClasse(String classeId) async {
    final db = await _base;
    final lignes = await db.query(
      'etudiants',
      where: 'classeId = ?', // le ? est remplacé par la valeur de whereArgs
      whereArgs: [classeId],
      orderBy: 'nom COLLATE NOCASE, prenom COLLATE NOCASE',
    );
    return lignes.map(Etudiant.fromMap).toList();
  }

  /// Modifie l'étudiant s'il existe déjà sinon l'ajoute
  Future<void> enregistrerEtudiant(Etudiant etudiant) async {
    final db = await _base;
    final lignesModifiees = await db.update(
      'etudiants',
      etudiant.toMap(),
      where: 'id = ?',
      whereArgs: [etudiant.id],
    );
    if (lignesModifiees == 0) {
      await db.insert('etudiants', etudiant.toMap());
    }
  }

  Future<void> supprimerEtudiant(String id) async {
    final db = await _base;
    await db.delete('etudiants', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- Outils ----------

  /// Fabrique un identifiant unique à partir de l'heure actuelle.
  static String nouvelId() => DateTime.now().microsecondsSinceEpoch.toString();
}