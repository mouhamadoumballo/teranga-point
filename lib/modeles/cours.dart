/// Heure au format HH:MM.
String heureMinute(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

class Cours {
  /// Passé ce délai, la base refuse les scans : garder la même valeur.
  static const dureeMax = Duration(hours: 4);

  final String id;
  final String classeId;
  final String? matiere;
  final DateTime debut;

  /// Null tant que le professeur n'a pas terminé le cours.
  final DateTime? fin;

  const Cours({
    required this.id,
    required this.classeId,
    required this.matiere,
    required this.debut,
    required this.fin,
  });

  factory Cours.fromMap(Map<String, dynamic> map) {
    final fin = map['fin'] as String?;
    return Cours(
      id: map['id'] as String,
      classeId: map['classeId'] as String,
      matiere: map['matiere'] as String?,
      debut: DateTime.parse(map['debut'] as String).toLocal(),
      fin: fin == null ? null : DateTime.parse(fin).toLocal(),
    );
  }

  bool estOuvert(DateTime maintenant) =>
      fin == null && maintenant.difference(debut) < dureeMax;

  String get titre => matiere ?? 'Cours du jour';

  /// Vide pour les pointages d'avant les cours : leur heure est inconnue.
  String get heure => fin == debut ? '' : heureMinute(debut);
}

/// Un cours et son nombre de présents.
typedef ResumeCours = ({Cours cours, int presents, int total});
