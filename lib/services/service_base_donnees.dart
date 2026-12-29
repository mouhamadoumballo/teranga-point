// Supabase exporte aussi une classe « Presence » (temps réel) : on la masque.
import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;

import '../modeles/classe.dart';
import '../modeles/cours.dart';
import '../modeles/etudiant.dart';
import '../modeles/presence.dart';
import '../modeles/profil.dart';
import '../modeles/resultat_scan.dart';

/// Toutes les lectures et écritures passent par l'API REST de Supabase.
class ServiceBaseDonnees {
  SupabaseClient get _api => Supabase.instance.client;

  // ---------- Compte ----------

  /// Rôle du compte connecté. Au premier appel, la base relie le compte de
  /// l'étudiant à sa fiche grâce à l'e-mail.
  Future<Profil> monProfil() async =>
      Profil.fromMap(await _api.rpc<Map<String, dynamic>>('mon_profil'));

  bool get estConnecte => _api.auth.currentSession != null;

  Future<void> seConnecter(String email, String motDePasse) =>
      _api.auth.signInWithPassword(email: email, password: motDePasse);

  Future<void> seDeconnecter() async {
    try {
      await _api.auth.signOut();
    } catch (_) {
      // Hors réseau, la session est quand même effacée de l'appareil.
    }
  }

  // ---------- Classes ----------

  Future<List<Classe>> chargerClasses() async {
    final lignes = await _api
        .from('classes')
        .select()
        .order('nom', ascending: true);
    return lignes.map(Classe.fromMap).toList();
  }

  Future<void> ajouterClasse(Classe classe) async {
    await _api.from('classes').insert(classe.toMap());
  }

  // ---------- Étudiants ----------

  Future<List<Etudiant>> chargerEtudiants() async {
    final lignes = await _api
        .from('etudiants')
        .select()
        .order('nom', ascending: true)
        .order('prenom', ascending: true);
    return lignes.map(Etudiant.fromMap).toList();
  }

  Future<List<Etudiant>> etudiantsDeLaClasse(String classeId) async {
    final lignes = await _api
        .from('etudiants')
        .select()
        .eq('classeId', classeId)
        .order('nom', ascending: true)
        .order('prenom', ascending: true);
    return lignes.map(Etudiant.fromMap).toList();
  }

  /// Ajoute l'étudiant, ou le modifie s'il existe déjà.
  Future<void> enregistrerEtudiant(Etudiant etudiant) async {
    await _api.from('etudiants').upsert(etudiant.toMap());
  }

  Future<void> supprimerEtudiant(String id) async {
    await _api.from('etudiants').delete().eq('id', id);
  }

  // ---------- Cours ----------

  /// Matières proposées à l'ouverture d'un cours.
  Future<List<String>> chargerMatieres() async {
    final passees = await _api
        .from('cours')
        .select('matiere')
        .not('matiere', 'is', null)
        .order('debut', ascending: false)
        .limit(200);
    var annuaire = <Map<String, dynamic>>[];
    try {
      annuaire = await _api.from('professeurs').select('matiere');
    } on PostgrestException {
      // L'annuaire est facultatif : sans lui, on garde les cours passés.
    }
    return {
      for (final ligne in [...annuaire, ...passees])
        if (ligne['matiere'] case final String matiere) matiere.trim(),
    }.where((m) => m.isNotEmpty).toList()..sort();
  }

  /// Les cours du jour, et celui d'hier soir s'il est encore ouvert.
  Future<List<ResumeCours>> coursDuJour(String classeId) async {
    final maintenant = DateTime.now();
    final minuit = DateTime(maintenant.year, maintenant.month, maintenant.day);
    final depuis = minuit.subtract(Cours.dureeMax).toUtc().toIso8601String();
    final lignes = await _api
        .from('cours')
        .select('*, presences(estPresent)')
        .eq('classeId', classeId)
        .gte('debut', depuis)
        .order('debut', ascending: true);

    return [
      for (final ligne in lignes)
        if (Cours.fromMap(ligne) case final cours
            when !cours.debut.isBefore(minuit) || cours.estOuvert(maintenant))
          (
            cours: cours,
            presents: _presents(ligne['presences'] as List<dynamic>),
            total: (ligne['presences'] as List<dynamic>).length,
          ),
    ];
  }

  /// Null si le cours a été annulé.
  Future<Cours?> chargerCours(String id) async {
    final ligne = await _api.from('cours').select().eq('id', id).maybeSingle();
    return ligne == null ? null : Cours.fromMap(ligne);
  }

  /// Ouvre un cours, ou rejoint celui déjà ouvert pour cette classe.
  Future<Cours> ouvrirCours(String classeId, String? matiere) async {
    final id = await _api.rpc<String>(
      'ouvrir_cours',
      params: {'p_classe': classeId, 'p_matiere': matiere},
    );
    return Cours.fromMap(
      await _api.from('cours').select().eq('id', id).single(),
    );
  }

  Future<void> terminerCours(String id) =>
      _api.rpc<void>('terminer_cours', params: {'p_cours': id});

  /// Supprime le cours et ses présences.
  Future<void> annulerCours(String id) =>
      _api.rpc<void>('annuler_cours', params: {'p_cours': id});

  /// Contenu du QR du moment, et secondes avant le suivant.
  Future<({String contenu, int secondes})> codeQr(String coursId) async {
    final code = await _api.rpc<Map<String, dynamic>>(
      'code_qr',
      params: {'p_cours': coursId},
    );
    return (
      contenu: code['contenu'] as String,
      secondes: code['secondes'] as int,
    );
  }

  // ---------- Présences ----------

  /// Pointage par l'étudiant : la base vérifie le code et décide.
  Future<(ResultatScan, DateTime?)> pointerQr(String contenu) async {
    final reponse = await _api.rpc<Map<String, dynamic>>(
      'pointer_qr',
      params: {'p_contenu': contenu},
    );
    final heure = reponse['heure'] as String?;
    return (
      ResultatScan.depuis(reponse['resultat']),
      heure == null ? null : DateTime.parse(heure).toLocal(),
    );
  }

  Future<List<Presence>> presencesDuCours(String coursId) async {
    final lignes = await _api.from('presences').select().eq('coursId', coursId);
    return lignes.map(Presence.fromMap).toList();
  }

  /// N'envoyer que les présences changées par le professeur : les scans reçus
  /// entre-temps ne sont pas écrasés.
  Future<void> corrigerPresences(List<Presence> modifiees) async {
    if (modifiees.isEmpty) return;
    await _api
        .from('presences')
        .upsert(
          modifiees.map((p) => {...p.toMap(), 'modifieParProf': true}).toList(),
          onConflict: 'etudiantId,coursId',
        );
  }

  // ---------- Historique et statistiques ----------

  Future<List<LigneHistorique>> historique({
    String? classeId,
    String? date,
  }) async {
    final lignes = await toutesLesPages((debut, fin) {
      var requete = _api
          .from('presences')
          .select(
            '*, cours(*), etudiants(nom, prenom, matricule), classes(nom)',
          );
      if (classeId != null) requete = requete.eq('classeId', classeId);
      if (date != null) requete = requete.eq('datePointage', date);
      return requete
          .order('datePointage', ascending: false)
          .order('id', ascending: true) // ordre stable d'une page à l'autre
          .range(debut, fin);
    });

    return lignes.map((ligne) {
      final etudiant = ligne['etudiants'] as Map<String, dynamic>;
      final classe = ligne['classes'] as Map<String, dynamic>?;
      return LigneHistorique.fromMap({
        ...ligne,
        'nom': etudiant['nom'],
        'prenom': etudiant['prenom'],
        'matricule': etudiant['matricule'],
        'classe': classe?['nom'] ?? '',
      });
    }).toList()..sort((a, b) {
      final parCours = b.cours.debut.compareTo(a.cours.debut);
      return parCours != 0 ? parCours : a.nomComplet.compareTo(b.nomComplet);
    });
  }

  /// Pour un étudiant connecté, la base ne renvoie que ses propres lignes.
  Future<List<LigneHistorique>> monAssiduite() => historique();

  Future<List<StatEtudiant>> statistiques({String? classeId}) async {
    var requete = _api
        .from('etudiants')
        .select('nom, prenom, matricule, presences(estPresent, cours(*))');
    if (classeId != null) requete = requete.eq('classeId', classeId);
    final lignes = await requete
        .order('nom', ascending: true)
        .order('prenom', ascending: true);

    final maintenant = DateTime.now();
    return lignes.map((ligne) {
      final finies = (ligne['presences'] as List<dynamic>).where((p) {
        final cours = (p as Map<String, dynamic>)['cours'];
        return !Cours.fromMap(cours as Map<String, dynamic>)
            .estOuvert(maintenant);
      }).toList();
      final presents = _presents(finies);
      return StatEtudiant.fromMap({
        ...ligne,
        'presents': presents,
        'absents': finies.length - presents,
      });
    }).toList();
  }

  // ---------- Outils ----------

  static String nouvelId() => DateTime.now().microsecondsSinceEpoch.toString();

  static int _presents(List<dynamic> presences) => presences
      .where((p) => (p as Map<String, dynamic>)['estPresent'] == true)
      .length;

  /// L'API renvoie au plus 1000 lignes par requête : on enchaîne les pages.
  static Future<List<T>> toutesLesPages<T>(
    Future<List<T>> Function(int debut, int fin) page,
  ) async {
    const taille = 1000;
    final lignes = <T>[];
    while (true) {
      final suite = await page(lignes.length, lignes.length + taille - 1);
      lignes.addAll(suite);
      if (suite.length < taille) return lignes;
    }
  }
}
