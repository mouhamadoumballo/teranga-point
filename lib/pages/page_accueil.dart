import 'package:material_ui/material_ui.dart';

import '../modeles/presence.dart';
import '../services/choix_theme.dart';
import '../services/service_base_donnees.dart';
import '../theme.dart';
import 'composants.dart';
import 'page_classes.dart';
import 'page_demarrage.dart';
import 'page_etudiants.dart';
import 'page_historique.dart';
import 'page_pointage.dart';
import 'page_statistiques.dart';

class PageAccueil extends StatelessWidget {
  final ServiceBaseDonnees? service;

  const PageAccueil({super.key, this.service});

  void _ouvrir(BuildContext context, Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (context) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Bandeau(
              children: [
                EnTeteAccueil(service: service),
                const SizedBox(height: 20),
                Text(
                  'Bienvenue sur TerangaPoint',
                  style: styleTitre(30, couleur: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(dateLongue(DateTime.now())),
              ],
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: SafeArea(top: false, child: _menu(context)),
          ),
        ],
      ),
    );
  }

  Widget _menu(BuildContext context) {
    return Padding(
      padding: margesAccueil(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Expanded(
            child: Carte(
              couleur: Couleurs.jaune,
              rayon: 24,
              padding: const EdgeInsets.all(24),
              onTap: () => _ouvrir(context, const PagePointage()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Icon(Icons.qr_code_scanner, size: 56),
                  const SizedBox(height: 24),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pointage', style: styleTitre(30)),
                      const Text(
                        'Ouvrir un cours et afficher le QR',
                        style: TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          _rangee([
            _tuile(
              context,
              Icons.person_outline,
              'Étudiants',
              'Fiches et comptes',
              const PageEtudiants(),
            ),
            _tuile(
              context,
              Icons.school_outlined,
              'Classes',
              'Groupes d\'étudiants',
              const PageClasses(),
            ),
          ]),
          _rangee([
            _tuile(
              context,
              Icons.history,
              'Historique',
              'Tous les cours',
              const PageHistorique(),
            ),
            _tuile(
              context,
              Icons.bar_chart,
              'Statistiques',
              'Taux de présence',
              const PageStatistiques(),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _rangee(List<Widget> tuiles) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [for (final t in tuiles) Expanded(child: t)],
    ),
  );

  Widget _tuile(
    BuildContext context,
    IconData icone,
    String titre,
    String detail,
    Widget page,
  ) => Carte(
    onTap: () => _ouvrir(context, page),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(icone, size: 30, color: context.palette.accent),
        const SizedBox(height: 24),
        Text(
          titre,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        Text(detail, style: TextStyle(color: context.palette.gris)),
      ],
    ),
  );
}

/// Nom de l'application, choix du thème et déconnexion, dans le bandeau des accueils.
class EnTeteAccueil extends StatelessWidget {
  final ServiceBaseDonnees? service;

  const EnTeteAccueil({super.key, this.service});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(
        child: Text(
          'TerangaPoint',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      const BoutonTheme(),
      BoutonDeconnexion(service: service),
    ],
  );
}

/// Choix du thème : celui de l'appareil, clair ou sombre.
class BoutonTheme extends StatelessWidget {
  const BoutonTheme({super.key});

  static const _choix = [
    (ThemeMode.system, 'Comme l\'appareil', Icons.brightness_auto),
    (ThemeMode.light, 'Clair', Icons.light_mode),
    (ThemeMode.dark, 'Sombre', Icons.dark_mode),
  ];

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: choixTheme,
    builder: (context, actuel, _) => PopupMenuButton<ThemeMode>(
      tooltip: 'Changer le thème',
      icon: Icon(_choix.firstWhere((c) => c.$1 == actuel).$3),
      iconColor: IconTheme.of(context).color,
      initialValue: actuel,
      onSelected: choixTheme.changer,
      itemBuilder: (context) => [
        for (final (mode, nom, icone) in _choix)
          CheckedPopupMenuItem(
            value: mode,
            checked: mode == actuel,
            child: Row(
              spacing: 12,
              children: [
                Icon(icone),
                Flexible(child: Text(nom)),
              ],
            ),
          ),
      ],
    ),
  );
}
