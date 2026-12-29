import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;

import 'pages/page_demarrage.dart';
import 'services/choix_theme.dart';
import 'theme.dart';

// Clé « publishable » : prévue pour être dans l'application. La protection
// vient des règles d'accès (RLS) de la base. Ne jamais mettre la clé secrète.
const _url = 'https://oxjquxqilhypobimvkmp.supabase.co';
const _clePublique = 'sb_publishable_MYysEy12D05Nrjz7rzhxUg_qo36N6_p';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: _url, publishableKey: _clePublique);
  await choixTheme.charger();
  runApp(const MonApplication());
}

class MonApplication extends StatelessWidget {
  const MonApplication({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: choixTheme,
      builder: (context, mode, _) => MaterialApp(
        title: 'TerangaPoint',
        debugShowCheckedModeBanner: false,
        theme: themeTeranga(),
        darkTheme: themeTeranga(Brightness.dark),
        themeMode: mode,
        home: const PageDemarrage(),
      ),
    );
  }
}
