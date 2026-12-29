class Presence {
  final String id;
  final String etudiantId;
  final String classeId;
  final String datePointage;
  final bool estPresent;

  const Presence({
    required this.id,
    required this.etudiantId,
    required this.classeId,
    required this.datePointage,
    required this.estPresent,
  });

  factory Presence.fromMap(Map<String, dynamic> map) {
    return Presence(
      id: map['id'] as String,
      etudiantId: map['etudiantId'] as String,
      classeId: map['classeId'] as String,
      datePointage: map['datePointage'] as String,
      estPresent: map['estPresent'] == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'etudiantId': etudiantId,
      'classeId': classeId,
      'datePointage': datePointage,
      'estPresent': estPresent ? 1 : 0,
    };
  }
}