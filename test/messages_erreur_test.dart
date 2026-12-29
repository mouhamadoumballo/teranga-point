import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;
import 'package:teranga_point/services/messages_erreur.dart';

void main() {
  test('messages compréhensibles', () {
    const reseau = 'Pas de connexion Internet. Réessayez.';
    const autre = 'Une erreur est survenue. Réessayez.';
    final cas = <Object, String>{
      AuthRetryableFetchException(message: 'x'): reseau,
      Exception('ClientException with SocketException: Failed host'): reseau,
      TimeoutException('x'): reseau,
      const AuthApiException(
        'Invalid login credentials',
        statusCode: '400',
        code: 'invalid_credentials',
      ): 'E-mail ou mot de passe incorrect.',
      const PostgrestException(message: 'Ce cours est terminé', code: 'P0001'):
          'Ce cours est terminé',
      const PostgrestException(message: 'duplicate key', code: '23505'):
          'Cette valeur est déjà utilisée.',
      const PostgrestException(message: 'secret', code: '42501'): autre,
      StateError('x'): autre,
    };
    cas.forEach(
      (e, attendu) => expect(messageErreur(e), attendu, reason: '$e'),
    );
  });
}
