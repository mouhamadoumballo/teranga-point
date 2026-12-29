import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Limite la largeur du contenu sur ordinateur.
class Etroit extends StatelessWidget {
  final Widget child;

  const Etroit({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: child,
    ),
  );
}

/// Même limite pour un contenu qui remplit la hauteur : [Etroit] y fausserait
/// le calcul de la hauteur minimale.
EdgeInsets margesAccueil(BuildContext context) {
  final cote = max(20.0, (MediaQuery.sizeOf(context).width - 640) / 2 + 20);
  return EdgeInsets.fromLTRB(cote, 24, cote, 20);
}

/// Grand taux qui rétrécit si la place manque (texte agrandi).
class GrandTaux extends StatelessWidget {
  final String texte;
  final double taille;
  final Color? couleur;

  const GrandTaux(this.texte, {super.key, required this.taille, this.couleur});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * 0.35,
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        texte,
        style: styleTitre(taille, couleur: couleur ?? context.palette.accent),
      ),
    ),
  );
}

/// Bandeau vert en haut des accueils et de la connexion.
class Bandeau extends StatelessWidget {
  final List<Widget> children;

  const Bandeau({super.key, required this.children});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.paddingOf(context).top + 16,
        24,
        28,
      ),
      decoration: const BoxDecoration(
        color: Couleurs.vert,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white, fontSize: 16),
        child: IconTheme.merge(
          data: const IconThemeData(color: Colors.white),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ),
    ),
  );
}

/// Surface arrondie, cliquable si [onTap] est donné. Sur une [couleur] de la
/// marque, le texte et les icônes prennent la teinte lisible dessus.
class Carte extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? couleur;
  final double rayon;
  final EdgeInsets padding;

  const Carte({
    super.key,
    required this.child,
    this.onTap,
    this.couleur,
    this.rayon = 16,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final marque = couleur;
    final encre = marque == null
        ? p.encre
        : ThemeData.estimateBrightnessForColor(marque) == Brightness.dark
        ? Colors.white
        : Couleurs.encre;
    return Material(
      color: marque ?? p.surface,
      textStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(color: encre),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(rayon),
        side: marque == null ? BorderSide(color: p.trait) : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        child: IconTheme.merge(
          data: IconThemeData(color: encre),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Ligne d'une liste : les lignes voisines forment une seule carte.
class LigneGroupe extends StatelessWidget {
  final bool premiere;
  final bool derniere;
  final Widget child;

  const LigneGroupe({
    super.key,
    required this.premiere,
    required this.derniere,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    const rayon = Radius.circular(16);
    return Material(
      color: context.palette.surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.vertical(
        top: premiere ? rayon : Radius.zero,
        bottom: derniere ? rayon : Radius.zero,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!premiere)
            Divider(height: 1, thickness: 1, color: context.palette.trait),
          child,
        ],
      ),
    );
  }
}

/// Champ avec son nom au-dessus, lus ensemble par un lecteur d'écran.
class Champ extends StatelessWidget {
  final String nom;
  final Widget child;

  const Champ({super.key, required this.nom, required this.child});

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(
          nom,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        child,
      ],
    ),
  );
}

/// Présent, absent ou en cours : une icône, un mot et une couleur.
class Pastille extends StatelessWidget {
  final bool present;
  final bool enCours;

  const Pastille({super.key, required this.present, this.enCours = false});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (texte, icone, fond, encre) = present
        ? ('Présent', Icons.check, p.vertPale, p.surVertPale)
        : enCours
        ? ('En cours', Icons.schedule, p.ambrePale, p.ambre)
        : ('Absent', Icons.close, p.rougePale, p.rouge);
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          Icon(icone, size: 16, color: encre),
          Text(
            texte,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: encre,
            ),
          ),
        ],
      ),
    );
  }
}

/// Initiales d'une personne.
class Initiales extends StatelessWidget {
  final String nom;

  const Initiales(this.nom, {super.key});

  @override
  Widget build(BuildContext context) {
    final lettres = nom
        .split(' ')
        .where((mot) => mot.isNotEmpty)
        .take(2)
        .map((mot) => mot.characters.first.toUpperCase())
        .join();
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.palette.vertPale,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          lettres,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: context.palette.surVertPale,
          ),
        ),
      ),
    );
  }
}

/// Barre d'un taux entre 0 et 1. Rouge sous 50 % inclus.
class BarreTaux extends StatelessWidget {
  final double taux;

  const BarreTaux(this.taux, {super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LinearProgressIndicator(
      value: taux,
      minHeight: 8,
      borderRadius: BorderRadius.circular(4),
      backgroundColor: context.palette.trait,
      color: taux > 0.5 ? context.palette.accent : context.palette.rouge,
    ),
  );
}

/// Boutons fixés en bas de l'écran, sur toute la largeur.
class ActionsBas extends StatelessWidget {
  final List<Widget> children;

  const ActionsBas({super.key, required this.children});

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Row(
            spacing: 12,
            children: [for (final c in children) Expanded(child: c)],
          ),
        ),
      ),
    ),
  );
}
