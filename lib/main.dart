import 'package:material_ui/material_ui.dart';
import 'pages/page_accueil.dart';

void main() {
  runApp(const MonApplication());
}

class MonApplication extends StatefulWidget {
  const MonApplication({super.key});

  @override
  State<MonApplication> createState() => _MonApplicationState();
}

class _MonApplicationState extends State<MonApplication> {

  bool modeSombre = false;

  void changerTheme() {
    setState(() {
      modeSombre = !modeSombre;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TerangaPoint',

      debugShowCheckedModeBanner: false,

      themeMode: modeSombre
          ? ThemeMode.dark
          : ThemeMode.light,

      // MODE CLAIR
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: Colors.grey.shade50,
      ),

      // MODE SOMBRE
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
      ),

      home: PageAccueil(
        modeSombre: modeSombre,
        changerTheme: changerTheme,
      ),
    );
  }
}