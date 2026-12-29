import 'package:material_ui/material_ui.dart';

import 'classes_page.dart';
import 'page_pointage.dart';
import 'historique_pointage.dart';
import 'tableau_de_bord.dart';

class PageAccueil extends StatelessWidget {

  final bool modeSombre;
  final VoidCallback changerTheme;

  const PageAccueil({
    super.key,
    required this.modeSombre,
    required this.changerTheme,
  });

  // Fonction permettant d'ouvrir une page
  void ouvrirPage(BuildContext context, Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => page,
      ),
    );
  }

  // Fonction permettant de créer un bouton
  Widget boutonNavigation({
    required BuildContext context,
    required String titre,
    required IconData icone,
    required VoidCallback action,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 60,

      child: ElevatedButton.icon(
        onPressed: action,

        icon: Icon(
          icone,
          size: 26,
        ),

        label: Text(
          titre,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),

        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    final couleurs = Theme.of(context).colorScheme;

    return Scaffold(

      // BARRE SUPERIEURE
      appBar: AppBar(
        title: const Text(
          'TerangaPoint',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        centerTitle: true,

        backgroundColor: couleurs.primary,
        foregroundColor: couleurs.onPrimary,

        actions: [

          // BOUTON MODE CLAIR / SOMBRE
          IconButton(
            tooltip: modeSombre
                ? 'Activer le mode clair'
                : 'Activer le mode sombre',

            onPressed: changerTheme,

            icon: Icon(
              modeSombre
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
          ),

        ],
      ),

      // CONTENU PRINCIPAL
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: Column(
              mainAxisSize: MainAxisSize.min,

              children: [

                // ICONE PRINCIPALE
                Icon(
                  Icons.fact_check,
                  size: 80,
                  color: couleurs.primary,
                ),

                const SizedBox(height: 20),

                // MESSAGE DE BIENVENUE
                const Text(
                  'Bienvenue sur TerangaPoint',
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Application de gestion des présences',
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 15,
                  ),
                ),

                const SizedBox(height: 35),

                // GESTION DES ETUDIANTS
                boutonNavigation(
                  context: context,
                  titre: 'Gestion des étudiants',
                  icone: Icons.people,

                  action: () {
                    ouvrirPage(
                      context,
                      const PageClasses(),
                    );
                  },
                ),

                const SizedBox(height: 15),

                // GESTION DES CLASSES
                boutonNavigation(
                  context: context,
                  titre: 'Gestion des classes',
                  icone: Icons.school,

                  action: () {
                    ouvrirPage(
                      context,
                      const PageClasses(),
                    );
                  },
                ),

                const SizedBox(height: 15),

                // SYSTEME DE POINTAGE
                boutonNavigation(
                  context: context,
                  titre: 'Pointage',
                  icone: Icons.how_to_reg,

                  action: () {
                    ouvrirPage(
                      context,
                      const PagePointage(),
                    );
                  },
                ),

                const SizedBox(height: 15),

                // HISTORIQUE
                boutonNavigation(
                  context: context,
                  titre: 'Historique',
                  icone: Icons.history,

                  action: () {
                    ouvrirPage(
                      context,
                      const HistoriquePointage(),
                    );
                  },
                ),

                const SizedBox(height: 15),

                // STATISTIQUES
                boutonNavigation(
                  context: context,
                  titre: 'Statistiques',
                  icone: Icons.bar_chart,

                  action: () {
                    ouvrirPage(
                      context,
                      const TableauDeBord(),
                    );
                  },
                ),

                const SizedBox(height: 35),

                // NOM DU GROUPE
                Text(
                  'Développé par Teranga Mobile',
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 13,
                    color: couleurs.onSurfaceVariant,
                  ),
                ),

              ],
            ),
          ),
        ),
      ),
    );
  }
}