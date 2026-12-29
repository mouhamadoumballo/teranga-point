import 'package:material_ui/material_ui.dart';

import '../services/messages_erreur.dart';
import '../services/service_base_donnees.dart';
import '../theme.dart';
import 'composants.dart';

class PageConnexion extends StatefulWidget {
  final ServiceBaseDonnees service;

  /// Raison du retour à la connexion, s'il y en a une.
  final String? message;
  final VoidCallback surConnecte;

  const PageConnexion({
    super.key,
    required this.service,
    required this.surConnecte,
    this.message,
  });

  @override
  State<PageConnexion> createState() => _PageConnexionState();
}

class _PageConnexionState extends State<PageConnexion> {
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _enCours = false;
  late String? _erreur = widget.message;

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    if (_enCours) return;
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    try {
      await widget.service.seConnecter(_email.text.trim(), _motDePasse.text);
      if (mounted) widget.surConnecte();
      return;
    } catch (e) {
      _erreur = messageErreur(e);
    }
    if (mounted) setState(() => _enCours = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Bandeau(
            children: [
              const SizedBox(height: 32),
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Couleurs.jaune,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.check, size: 38, color: Couleurs.encre),
              ),
              const SizedBox(height: 24),
              Text(
                'TerangaPoint',
                style: styleTitre(36, couleur: Colors.white),
              ),
              const SizedBox(height: 6),
              const Text('Le pointage des cours, classe INGC2, ESMT Dakar'),
            ],
          ),
          Etroit(child: _formulaire()),
        ],
      ),
    );
  }

  Widget _formulaire() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          Champ(
            nom: 'E-mail',
            child: TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
            ),
          ),
          Champ(
            nom: 'Mot de passe',
            child: TextField(
              controller: _motDePasse,
              obscureText: true,
              onSubmitted: (_) => _seConnecter(),
            ),
          ),
          if (_erreur case final erreur?)
            Text(erreur, style: TextStyle(color: context.palette.rouge)),
          FilledButton(
            onPressed: _enCours ? null : _seConnecter,
            child: Text(_enCours ? 'Connexion…' : 'Se connecter'),
          ),
          Text(
            'Pas encore de compte ? Demandez-le à votre professeur.',
            style: TextStyle(color: context.palette.gris),
          ),
        ],
      ),
    );
  }
}
