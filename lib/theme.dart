import 'package:material_ui/material_ui.dart';

/// Couleurs de la marque, identiques dans les deux thèmes.
abstract final class Couleurs {
  static const vert = Color(0xFF0F6B3E);
  static const jaune = Color(0xFFF2B705);

  /// Texte et icônes posés sur le jaune.
  static const encre = Color(0xFF14231A);

  /// Fond de l'écran de scan.
  static const nuit = Color(0xFF101A14);
}

/// Couleurs qui changent entre le thème clair et le thème sombre.
class Palette {
  final Color fond, surface, encre, gris, trait, contour, piste;
  final Color accent, surAccent;
  final Color vertPale, surVertPale;
  final Color rouge, rougePale;
  final Color ambre, ambrePale;

  const Palette._({
    required this.fond,
    required this.surface,
    required this.encre,
    required this.gris,
    required this.trait,
    required this.contour,
    required this.piste,
    required this.accent,
    required this.surAccent,
    required this.vertPale,
    required this.surVertPale,
    required this.rouge,
    required this.rougePale,
    required this.ambre,
    required this.ambrePale,
  });

  static const clair = Palette._(
    fond: Color(0xFFF3F6F1),
    surface: Colors.white,
    encre: Couleurs.encre,
    gris: Color(0xFF52625A),
    trait: Color(0xFFDCE4DB),
    contour: Color(0xFF8A9A90),
    piste: Color(0xFF718078),
    accent: Couleurs.vert,
    surAccent: Colors.white,
    vertPale: Color(0xFFDFEFE3),
    surVertPale: Color(0xFF0A4F2D),
    rouge: Color(0xFFB3261E),
    rougePale: Color(0xFFFBE4E1),
    ambre: Color(0xFF7A4F00),
    ambrePale: Color(0xFFFFEDC2),
  );

  static const sombre = Palette._(
    fond: Color(0xFF0F1612),
    surface: Color(0xFF1B251F),
    encre: Color(0xFFE8F0EA),
    gris: Color(0xFFA9B8AF),
    trait: Color(0xFF2E3B33),
    contour: Color(0xFF74857B),
    piste: Color(0xFF5A6B61),
    accent: Color(0xFF6FCF97),
    surAccent: Color(0xFF0A2A18),
    vertPale: Color(0xFF1F3D2C),
    surVertPale: Color(0xFFA6E3BE),
    rouge: Color(0xFFFF8A80),
    rougePale: Color(0xFF4A211E),
    ambre: Color(0xFFFFD27A),
    ambrePale: Color(0xFF45340F),
  );

  static Palette pour(Brightness luminosite) =>
      luminosite == Brightness.dark ? sombre : clair;
}

extension PaletteDuTheme on BuildContext {
  Palette get palette => Palette.pour(Theme.of(this).brightness);
}

/// Titre en gras, à la taille voulue.
TextStyle styleTitre(double taille, {Color? couleur}) => TextStyle(
  fontSize: taille,
  fontWeight: FontWeight.w700,
  height: 1.15,
  color: couleur,
);

ThemeData themeTeranga([Brightness luminosite = Brightness.light]) {
  final p = Palette.pour(luminosite);
  final formeBouton = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  const tailleBouton = Size(64, 52);
  // Part des styles de Material pour garder la police de la plateforme.
  final textes = ThemeData().textTheme;
  final texteBouton = textes.labelLarge!.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
  OutlineInputBorder bordure(Color couleur, [double largeur = 1.5]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: couleur, width: largeur),
      );

  return ThemeData(
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: Couleurs.vert,
          brightness: luminosite,
        ).copyWith(
          primary: p.accent,
          onPrimary: p.surAccent,
          surface: p.fond,
          onSurface: p.encre,
          onSurfaceVariant: p.gris,
          error: p.rouge,
        ),
    scaffoldBackgroundColor: p.fond,
    appBarTheme: AppBarTheme(
      backgroundColor: p.fond,
      foregroundColor: p.encre,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textes.titleLarge!.merge(
        styleTitre(24, couleur: p.encre),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: tailleBouton,
        shape: formeBouton,
        textStyle: texteBouton,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: tailleBouton,
        shape: formeBouton,
        textStyle: texteBouton,
        backgroundColor: p.surface,
        side: BorderSide(color: p.accent, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: texteBouton,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      enabledBorder: bordure(p.contour),
      focusedBorder: bordure(p.accent, 2),
      errorBorder: bordure(p.rouge),
      focusedErrorBorder: bordure(p.rouge, 2),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.surface,
      side: BorderSide(color: p.contour),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (etats) =>
            etats.contains(WidgetState.selected) ? p.surAccent : Colors.white,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (etats) => etats.contains(WidgetState.selected) ? p.accent : p.piste,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}
