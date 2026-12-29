import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;

/// Traduit une exception en message lisible par l'utilisateur.
String messageErreur(Object erreur) {
  // « dart:io » n'existe pas sur le web : on reconnaît le texte de l'erreur.
  final texte = erreur.toString();
  if (erreur is AuthRetryableFetchException ||
      erreur is TimeoutException ||
      texte.contains('ClientException') ||
      texte.contains('SocketException')) {
    return 'Pas de connexion Internet. Réessayez.';
  }
  if (erreur is AuthException && erreur.code == 'invalid_credentials') {
    return 'E-mail ou mot de passe incorrect.';
  }
  if (erreur is PostgrestException) {
    // P0001 : message écrit en français dans nos fonctions SQL.
    if (erreur.code == 'P0001') return erreur.message;
    if (erreur.code == '23505') return 'Cette valeur est déjà utilisée.';
  }
  return 'Une erreur est survenue. Réessayez.';
}
