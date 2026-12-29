class Etudiant {
  final String id;
  final String nom;
  final String prenom;
  final String matricule;
  final String classeId;

  const Etudiant({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.matricule,
    required this.classeId,
  });

  String get nomComplet => '$prenom $nom';

  factory Etudiant.fromMap(Map<String, dynamic> map) {
    return Etudiant(
      id: map['id'] as String,
      nom: map['nom'] as String,
      prenom: map['prenom'] as String,
      matricule: map['matricule'] as String,
      classeId: map['classeId'] as String,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'nom': nom,
    'prenom': prenom,
    'matricule': matricule,
    'classeId': classeId,
  };
}