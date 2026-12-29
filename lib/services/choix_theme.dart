import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

/// Thème choisi, gardé sur l'appareil.
final choixTheme = ChoixTheme();

class ChoixTheme extends ValueNotifier<ThemeMode> {
  ChoixTheme() : super(ThemeMode.system);

  static const _cle = 'theme';

  /// Relit le choix. Sans choix lisible, l'application suit l'appareil.
  Future<void> charger() async {
    try {
      final nom = (await SharedPreferences.getInstance()).getString(_cle);
      value = ThemeMode.values.asNameMap()[nom] ?? ThemeMode.system;
    } catch (e) {
      debugPrint('Thème non relu : $e');
    }
  }

  Future<void> changer(ThemeMode mode) async {
    value = mode;
    try {
      await (await SharedPreferences.getInstance()).setString(_cle, mode.name);
    } catch (e) {
      debugPrint('Thème non enregistré : $e');
    }
  }
}
