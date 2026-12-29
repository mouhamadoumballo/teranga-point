import 'cours.dart';

class Presence {
  final String id;
  final String etudiantId;
  final String classeId;
  final String datePointage;
  final bool estPresent;
  final String coursId;

  /// Rempli par la base quand l'étudiant scanne le QR.
  final DateTime? heureArrivee;

  /// Vrai si le professeur a fixé cette présence : un scan ne la change plus.
  final bool modifieParProf;

  const Presence({
    required this.id,
    required this.etudiantId,
    required this.classeId,
    required this.datePointage,
    required this.estPresent,
    required this.coursId,
    this.heureArrivee,
    this.modifieParProf = false,
  });

  factory Presence.fromMap(Map<String, dynamic> map) {
    final heure = map['heureArrivee'] as String?;
    return Presence(
      id: map['id'] as String,
      etudiantId: map['etudiantId'] as String,
      classeId: map['classeId'] as String,
      datePointage: map['datePointage'] as String,
      estPresent: map['estPresent'] as bool,
      coursId: map['coursId'] as String,
      heureArrivee: heure == null ? null : DateTime.parse(heure).toLocal(),
      modifieParProf: map['modifieParProf'] as bool? ?? false,
    );
  }

  /// Sans l'heure d'arrivée : seule la base l'écrit.
  Map<String, dynamic> toMap() => {
    'id': id,
    'etudiantId': etudiantId,
    'classeId': classeId,
    'datePointage': datePointage,
    'estPresent': estPresent,
    'coursId': coursId,
    'modifieParProf': modifieParProf,
  };
}

/// Format de date enregistré dans la base : AAAA-MM-JJ.
String dateIso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// « 1 absence », « 3 absences ».
String enNombre(int n, String mot) => '$n $mot${n > 1 ? 's' : ''}';

const _jours = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
];
const _mois = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

/// Date lisible : « Mardi 29 décembre 2026 ».
String dateLongue(DateTime d) {
  final jour = _jours[d.weekday - 1];
  return '${jour[0].toUpperCase()}${jour.substring(1)} '
      '${d.day == 1 ? '1er' : d.day} ${_mois[d.month - 1]} ${d.year}';
}

/// Une ligne de l'historique : la présence et l'étudiant concerné.
class LigneHistorique {
  final Presence presence;
  final Cours cours;
  final String nomComplet;
  final String matricule;
  final String classe;

  const LigneHistorique({
    required this.presence,
    required this.cours,
    required this.nomComplet,
    required this.matricule,
    required this.classe,
  });

  factory LigneHistorique.fromMap(Map<String, dynamic> map) => LigneHistorique(
    presence: Presence.fromMap(map),
    cours: Cours.fromMap(map['cours'] as Map<String, dynamic>),
    nomComplet: '${map['prenom']} ${map['nom']}',
    matricule: map['matricule'] as String,
    classe: map['classe'] as String,
  );
}

/// Présences et absences, sans les cours encore ouverts.
class Bilan {
  final int presents;
  final int absents;

  const Bilan({required this.presents, required this.absents});

  factory Bilan.de(Iterable<LigneHistorique> lignes, DateTime maintenant) {
    final finies = lignes.where((l) => !l.cours.estOuvert(maintenant)).toList();
    final presents = finies.where((l) => l.presence.estPresent).length;
    return Bilan(presents: presents, absents: finies.length - presents);
  }

  int get total => presents + absents;

  double get taux => total == 0 ? 0 : presents / total;

  String get pourcentage =>
      total == 0 ? '—' : '${(presents * 100 / total).round()} %';
}

/// Le bilan d'un étudiant.
class StatEtudiant {
  final String nomComplet;
  final String matricule;
  final int presents;
  final int absents;

  const StatEtudiant({
    required this.nomComplet,
    required this.matricule,
    required this.presents,
    required this.absents,
  });

  int get total => presents + absents;

  /// Null si l'étudiant n'a jamais été pointé.
  double? get taux => total == 0 ? null : presents / total;

  factory StatEtudiant.fromMap(Map<String, dynamic> map) => StatEtudiant(
    nomComplet: '${map['prenom']} ${map['nom']}',
    matricule: map['matricule'] as String,
    presents: map['presents'] as int,
    absents: map['absents'] as int,
  );
}
