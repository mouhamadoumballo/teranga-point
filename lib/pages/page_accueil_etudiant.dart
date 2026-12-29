import 'package:material_ui/material_ui.dart';

import '../modeles/presence.dart';
import '../modeles/profil.dart';
import '../services/service_base_donnees.dart';
import '../theme.dart';
import 'composants.dart';
import 'page_accueil.dart' show EnTeteAccueil;
import 'page_assiduite.dart';
import 'page_scan.dart';

class PageAccueilEtudiant extends StatefulWidget {
  final Profil profil;
  final ServiceBaseDonnees? service;

  const PageAccueilEtudiant({super.key, required this.profil, this.service});

  @override
  State<PageAccueilEtudiant> createState() => _PageAccueilEtudiantState();
}

class _PageAccueilEtudiantState extends State<PageAccueilEtudiant> {
  /// Null tant que le bilan n'est pas lu, ou si la lecture échoue.
  Bilan? _bilan;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    Bilan? bilan;
    try {
      final lignes = await (widget.service ?? ServiceBaseDonnees())
          .monAssiduite();
      bilan = Bilan.de(lignes, DateTime.now());
    } catch (_) {
      // Simple aperçu : la page « Mon assiduité » affiche l'erreur.
    }
    if (mounted) setState(() => _bilan = bilan);
  }

  Future<void> _ouvrir(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (context) => page),
    );
    if (mounted) await _charger();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Bandeau(
              children: [
                EnTeteAccueil(service: widget.service),
                const SizedBox(height: 20),
                Text(
                  'Bonjour ${widget.profil.prenom ?? ''}'.trim(),
                  style: styleTitre(34, couleur: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(dateLongue(DateTime.now())),
              ],
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: SafeArea(top: false, child: _actions()),
          ),
        ],
      ),
    );
  }

  Widget _actions() {
    final bilan = _bilan;
    return Padding(
      padding: margesAccueil(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Expanded(
            child: Carte(
              couleur: Couleurs.jaune,
              rayon: 24,
              padding: const EdgeInsets.all(24),
              onTap: () => _ouvrir(PageScan(service: widget.service)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.qr_code_scanner, size: 104),
                  const SizedBox(height: 18),
                  Text(
                    'Scanner le QR',
                    textAlign: TextAlign.center,
                    style: styleTitre(28),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Visez le code affiché par le professeur',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
          Carte(
            padding: const EdgeInsets.all(20),
            onTap: () => _ouvrir(PageAssiduite(service: widget.service)),
            child: Row(
              spacing: 16,
              children: [
                Icon(
                  Icons.event_available,
                  size: 28,
                  color: context.palette.accent,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mon assiduité',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        bilan == null || bilan.total == 0
                            ? 'Voir mes cours'
                            : '${enNombre(bilan.presents, 'présence')}\n'
                                  '${enNombre(bilan.absents, 'absence')}',
                        style: TextStyle(color: context.palette.gris),
                      ),
                    ],
                  ),
                ),
                if (bilan != null && bilan.total > 0)
                  GrandTaux(bilan.pourcentage, taille: 28),
                Icon(Icons.chevron_right, color: context.palette.gris),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
