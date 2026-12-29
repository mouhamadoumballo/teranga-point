enum Role { enseignant, etudiant, aucun }

/// Ce que la base sait du compte connecté.
class Profil {
  final Role role;
  final String? etudiantId;
  final String? prenom;
  final String? nom;
  final String? classeId;

  const Profil({
    required this.role,
    this.etudiantId,
    this.prenom,
    this.nom,
    this.classeId,
  });

  factory Profil.fromMap(Map<String, dynamic> map) => Profil(
    role: switch (map['role']) {
      'enseignant' => Role.enseignant,
      'etudiant' => Role.etudiant,
      _ => Role.aucun,
    },
    etudiantId: map['etudiantId'] as String?,
    prenom: map['prenom'] as String?,
    nom: map['nom'] as String?,
    classeId: map['classeId'] as String?,
  );
}
