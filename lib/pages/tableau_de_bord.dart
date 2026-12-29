
import 'package:material_ui/material_ui.dart';

import '../services/storage_services.dart';

class TableauDeBord extends StatefulWidget {
  const TableauDeBord({super.key});

  @override
  State<TableauDeBord> createState() => _TableauDeBordState();
}

class _TableauDeBordState extends State<TableauDeBord> {
  final service = ServiceBaseDonnees();

  int nombreClasses = 0;
  int nombreEtudiants = 0;
  int presents = 0;
  int absents = 0;

  bool chargement = true;

  @override
  void initState() {
    super.initState();
    chargerStatistiques();
  }

 Future<void> chargerStatistiques() async {
  try {
    final maintenant = DateTime.now();

    final date =
        '${maintenant.year}-${maintenant.month.toString().padLeft(2, '0')}-${maintenant.day.toString().padLeft(2, '0')}';

    final classes = await service.chargerClasses();
    final etudiants = await service.chargerEtudiants();
    final pointages = await service.chargerToutesPresences(date);

    if (!mounted) return;

    setState(() {
      nombreClasses = classes.length;
      nombreEtudiants = etudiants.length;
      presents = pointages.where((p) => p.estPresent).length;
      absents = pointages.where((p) => !p.estPresent).length;
      chargement = false;
    });
  } catch (e) {
    if (!mounted) return;

    setState(() => chargement = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erreur : $e')),
    );
  }
}

  Widget carteStatistique(
    String titre,
    int valeur,
    IconData icone,
    Color couleur,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icone, color: couleur, size: 35),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  style: const TextStyle(color: Colors.grey),
                ),
                Text(
                  '$valeur',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: couleur,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalPointages = presents + absents;

    final taux = totalPointages == 0
        ? 0.0
        : presents / totalPointages * 100;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: chargerStatistiques,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: chargerStatistiques,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Vue générale',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),

                  carteStatistique(
                    'Nombre de classes',
                    nombreClasses,
                    Icons.school,
                    Colors.blue,
                  ),

                  carteStatistique(
                    'Nombre d’étudiants',
                    nombreEtudiants,
                    Icons.people,
                    Colors.orange,
                  ),

                  carteStatistique(
                    'Étudiants présents aujourd’hui',
                    presents,
                    Icons.check_circle,
                    Colors.green,
                  ),

                  carteStatistique(
                    'Étudiants absents aujourd’hui',
                    absents,
                    Icons.cancel,
                    Colors.red,
                  ),

                  const SizedBox(height: 20),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Text(
                            'Taux de présence du jour',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 15),
                          Text(
                            '${taux.toStringAsFixed(1)} %',
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: taux / 100,
                            minHeight: 12,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
