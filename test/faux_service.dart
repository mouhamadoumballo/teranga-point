import 'package:teranga_point/modeles/classe.dart';
import 'package:teranga_point/modeles/cours.dart';
import 'package:teranga_point/modeles/etudiant.dart';
import 'package:teranga_point/modeles/presence.dart';
import 'package:teranga_point/modeles/profil.dart';
import 'package:teranga_point/modeles/resultat_scan.dart';
import 'package:teranga_point/services/service_base_donnees.dart';

/// Service en mémoire : aucune requête réseau.
class FauxService extends ServiceBaseDonnees {
  static final coupure = Exception('ClientException with SocketException');

  bool connecte = true;
  Profil profil = const Profil(role: Role.enseignant);
  Object? erreur;
  int deconnexions = 0;

  List<Etudiant> etudiants = [];
  Map<String, Presence> presences = {};
  Cours? cours;
  int secondes = 30;

  /// Retarde le scan, et la lecture des présences (déjà lues à l'appel).
  Future<void>? attente;

  /// Ne touche que la lecture du cours, pas l'enregistrement.
  Object? erreurLecture;
  int appelsQr = 0;
  List<Presence> corrigees = [];
  int terminaisons = 0;
  int annulations = 0;

  ResultatScan resultat = ResultatScan.ok;
  List<String> scans = [];
  List<LigneHistorique> lignes = [];
  List<StatEtudiant> stats = const [];

  T _ou<T>(T valeur) {
    if (erreur case final e?) throw e;
    return valeur;
  }

  @override
  bool get estConnecte => connecte;

  @override
  Future<void> seConnecter(String email, String motDePasse) async {
    _ou(null);
    connecte = true;
  }

  @override
  Future<void> seDeconnecter() async {
    deconnexions++;
    connecte = false;
  }

  @override
  Future<Profil> monProfil() async => _ou(profil);

  @override
  Future<List<Classe>> chargerClasses() async =>
      _ou(const [Classe(id: 'c1', nom: 'INGC2')]);

  @override
  Future<List<String>> chargerMatieres() async => _ou(const ['Réseaux']);

  @override
  Future<List<ResumeCours>> coursDuJour(String classeId) async => _ou([
    if (cours case final c?)
      (
        cours: c,
        presents: presences.values.where((p) => p.estPresent).length,
        total: presences.length,
      ),
  ]);

  @override
  Future<Cours?> chargerCours(String id) async {
    if (erreurLecture case final e?) throw e;
    return _ou(cours);
  }

  @override
  Future<Cours> ouvrirCours(String classeId, String? matiere) async =>
      _ou(cours = unCours(matiere: matiere));

  @override
  Future<void> terminerCours(String id) async {
    _ou(null);
    terminaisons++;
    cours = unCours(ouvert: false);
  }

  @override
  Future<void> annulerCours(String id) async {
    _ou(null);
    annulations++;
    cours = null;
  }

  @override
  Future<List<Etudiant>> etudiantsDeLaClasse(String classeId) async =>
      _ou(etudiants);

  @override
  Future<List<Presence>> presencesDuCours(String coursId) async {
    final lues = _ou(presences.values.toList());
    await attente;
    return lues;
  }

  @override
  Future<void> corrigerPresences(List<Presence> modifiees) async {
    _ou(null);
    corrigees = modifiees;
    for (final p in modifiees) {
      presences[p.etudiantId] = p;
    }
  }

  @override
  Future<({String contenu, int secondes})> codeQr(String coursId) async {
    appelsQr++;
    return _ou((contenu: 'TP1:k:$appelsQr', secondes: secondes));
  }

  @override
  Future<(ResultatScan, DateTime?)> pointerQr(String contenu) async {
    scans.add(contenu);
    await attente;
    return _ou((resultat, DateTime(2026, 12, 29, 8, 5)));
  }

  @override
  Future<List<LigneHistorique>> historique({
    String? classeId,
    String? date,
  }) async => _ou(lignes);

  @override
  Future<List<StatEtudiant>> statistiques({String? classeId}) async =>
      _ou(stats);

  @override
  Future<List<Etudiant>> chargerEtudiants() async => _ou(etudiants);

  @override
  Future<void> enregistrerEtudiant(Etudiant etudiant) async {
    _ou(null);
    etudiants = [
      for (final e in etudiants)
        if (e.id != etudiant.id) e,
      etudiant,
    ];
  }
}

Cours unCours({
  String id = 'k',
  bool ouvert = true,
  String? matiere = 'Réseaux',
  int ilYA = 60,
}) {
  final debut = DateTime.now().subtract(Duration(minutes: ilYA));
  return Cours(
    id: id,
    classeId: 'c1',
    matiere: matiere,
    debut: debut,
    fin: ouvert ? null : debut.add(const Duration(minutes: 30)),
  );
}

Etudiant unEtudiant(String id, String prenom) => Etudiant(
  id: id,
  nom: 'Diop',
  prenom: prenom,
  matricule: 'M-$id',
  classeId: 'c1',
);

Presence unePresence(
  String etudiantId,
  bool present, {
  String date = '2026-12-29',
}) => Presence(
  id: '${etudiantId}_k',
  etudiantId: etudiantId,
  classeId: 'c1',
  datePointage: date,
  estPresent: present,
  coursId: 'k',
  heureArrivee: present ? DateTime(2026, 12, 29, 8, 5) : null,
);
