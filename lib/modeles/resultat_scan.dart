import 'cours.dart';

/// Réponses possibles de la fonction « pointer_qr » de la base.
enum ResultatScan {
  ok('ok'),
  dejaPresent('deja_present'),
  codeExpire('code_expire'),
  coursFerme('cours_ferme'),
  mauvaiseClasse('mauvaise_classe'),
  corrigeParProf('corrige_par_prof'),
  qrInvalide('qr_invalide');

  final String code;

  const ResultatScan(this.code);

  static ResultatScan depuis(Object? code) =>
      values.firstWhere((r) => r.code == code, orElse: () => qrInvalide);
}

String messageScan(
  ResultatScan resultat,
  DateTime? heure,
) => switch (resultat) {
  ResultatScan.ok =>
    'Présence enregistrée à ${heureMinute(heure ?? DateTime.now())}',
  ResultatScan.dejaPresent => 'Vous êtes déjà pointé pour ce cours',
  ResultatScan.codeExpire => 'Ce QR a expiré. Scannez celui affiché maintenant',
  ResultatScan.coursFerme => 'Le pointage de ce cours est terminé',
  ResultatScan.mauvaiseClasse => 'Ce cours n\'est pas celui de votre classe',
  ResultatScan.corrigeParProf =>
    'Votre présence a été fixée par le professeur. Adressez-vous à lui',
  ResultatScan.qrInvalide => 'Ce QR n\'est pas un QR TerangaPoint',
};
