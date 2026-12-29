import 'package:material_ui/material_ui.dart';

import '../modeles/profil.dart';
import '../services/messages_erreur.dart';
import '../services/service_base_donnees.dart';
import 'page_accueil.dart';
import 'page_accueil_etudiant.dart';
import 'page_connexion.dart';

/// Première page : connexion, ou accueil selon le rôle donné par la base.
class PageDemarrage extends StatefulWidget {
  final ServiceBaseDonnees? service;

  const PageDemarrage({super.key, this.service});

  @override
  State<PageDemarrage> createState() => _PageDemarrageState();
}

class _PageDemarrageState extends State<PageDemarrage> {
  late final _service = widget.service ?? ServiceBaseDonnees();
  Profil? _profil;
  String? _erreur;
  String? _refus;
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _verifier();
  }

  Future<void> _verifier() async {
    setState(() {
      _chargement = true;
      _erreur = null;
      _refus = null;
      _profil = null;
    });
    try {
      if (_service.estConnecte) {
        final profil = await _service.monProfil();
        if (profil.role == Role.aucun) {
          await _service.seDeconnecter();
          _refus = 'Ce compte n\'est relié à aucun étudiant ni enseignant.';
        } else {
          _profil = profil;
        }
      }
    } catch (e) {
      _erreur = messageErreur(e);
    }
    if (mounted) setState(() => _chargement = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_erreur case final erreur?) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('TerangaPoint'),
          actions: [BoutonDeconnexion(service: _service)],
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              Text(erreur, textAlign: TextAlign.center),
              FilledButton(
                onPressed: _verifier,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }
    final profil = _profil;
    if (profil == null) {
      return PageConnexion(
        service: _service,
        message: _refus,
        surConnecte: _verifier,
      );
    }
    return profil.role == Role.enseignant
        ? PageAccueil(service: _service)
        : PageAccueilEtudiant(profil: profil, service: _service);
  }
}

/// Ferme la session et revient à la connexion.
class BoutonDeconnexion extends StatelessWidget {
  final ServiceBaseDonnees? service;

  const BoutonDeconnexion({super.key, this.service});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Se déconnecter',
      color: IconTheme.of(context).color,
      icon: const Icon(Icons.logout),
      onPressed: () async {
        final navigation = Navigator.of(context);
        await (service ?? ServiceBaseDonnees()).seDeconnecter();
        await navigation.pushAndRemoveUntil(
          MaterialPageRoute<void>(
            builder: (context) => PageDemarrage(service: service),
          ),
          (route) => false,
        );
      },
    );
  }
}
