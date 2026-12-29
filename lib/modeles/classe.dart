class Classe {
  final String id;
  final String nom;

  const Classe({required this.id, required this.nom});

  /// Map -> objet : utilisé quand on LIT les données enregistrées.
  factory Classe.fromMap(Map<String, dynamic> map) {
    return Classe(id: map['id'] as String, nom: map['nom'] as String);
  }

  /// Objet -> Map : utilisé quand on ENREGISTRE les données.
  Map<String, dynamic> toMap() => {'id': id, 'nom': nom};
}
