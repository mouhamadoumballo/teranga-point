
import 'package:material_ui/material_ui.dart';

import '../models/classe.dart';
import '../models/etudiant.dart';
import '../models/presence.dart';
import '../services/storage_services.dart';

class HistoriquePointage extends StatefulWidget {
  const HistoriquePointage({super.key});

  @override
  State<HistoriquePointage> createState() => _HistoriquePointageState();
}

class _HistoriquePointageState extends State<HistoriquePointage> {
  final ServiceBaseDonnees service = ServiceBaseDonnees();

  List<Classe> classes = [];
  List<Presence> presences = [];
  Map<String, Etudiant> etudiantsParId = {};

  String? classeSelectionnee;
  DateTime dateSelectionnee = DateTime.now();

  bool chargement = false;

  @override
  void initState() {
    super.initState();
    chargerClasses();
  }

  Future<void> chargerClasses() async {
    final resultat = await service.chargerClasses();

    if (!mounted) return;

    setState(() {
      classes = resultat;
    });
  }

  Future<void> chargerHistorique() async {
    if (classeSelectionnee == null) return;

    setState(() => chargement = true);

    try {
      final date =
          '${dateSelectionnee.year}-${dateSelectionnee.month.toString().padLeft(2, '0')}-${dateSelectionnee.day.toString().padLeft(2, '0')}';

      final resultat = await service.chargerPresences(
        classeSelectionnee!,
        date,
      );

      final etudiants = await service.etudiantsDeLaClasse(
        classeSelectionnee!,
      );

      if (!mounted) return;

      setState(() {
        presences = resultat;
        etudiantsParId = {
          for (final etudiant in etudiants) etudiant.id: etudiant,
        };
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

  Future<void> choisirDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: dateSelectionnee,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (date != null) {
      setState(() => dateSelectionnee = date);
      await chargerHistorique();
    }
  }

  @override
  Widget build(BuildContext context) {
    final presents = presences.where((p) => p.estPresent).length;
    final absents = presences.where((p) => !p.estPresent).length;

    final taux = presences.isEmpty
        ? 0.0
        : (presents / presences.length) * 100;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des pointages'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: classeSelectionnee,
              decoration: const InputDecoration(
                labelText: 'Choisir une classe',
                border: OutlineInputBorder(),
              ),
              items: classes.map((classe) {
                return DropdownMenuItem(
                  value: classe.id,
                  child: Text(classe.nom),
                );
              }).toList(),
              onChanged: (valeur) async {
                setState(() {
                  classeSelectionnee = valeur;
                  presences = [];
                });
                await chargerHistorique();
              },
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: choisirDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  'Date : ${dateSelectionnee.day}/${dateSelectionnee.month}/${dateSelectionnee.year}',
                ),
              ),
            ),

            const SizedBox(height: 20),

            if (chargement)
              const CircularProgressIndicator()
            else if (classeSelectionnee != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text(
                        'Statistiques du pointage',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 15),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              Text(
                                '$presents',
                                style: const TextStyle(
                                  fontSize: 24,
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Text('Présents'),
                            ],
                          ),
                          Column(
                            children: [
                              Text(
                                '$absents',
                                style: const TextStyle(
                                  fontSize: 24,
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Text('Absents'),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      Text(
                        'Taux de présence : ${taux.toStringAsFixed(1)} %',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      LinearProgressIndicator(
                        value: taux / 100,
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.green,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 15),

              Expanded(
                child: presences.isEmpty
                    ? const Center(
                        child: Text('Aucun pointage pour cette date'),
                      )
                    : ListView.builder(
                        itemCount: presences.length,
                        itemBuilder: (context, index) {
                          final presence = presences[index];

                          final etudiant =
                              etudiantsParId[presence.etudiantId];

                          return Card(
                            child: ListTile(
                              leading: Icon(
                                presence.estPresent
                                    ? Icons.check_circle
                                    : Icons.cancel,
                                color: presence.estPresent
                                    ? Colors.green
                                    : Colors.red,
                              ),
                              title: Text(
                                etudiant?.nomComplet ??
                                    presence.etudiantId,
                              ),
                              subtitle: Text(
                                etudiant?.matricule ??
                                    'Matricule indisponible',
                              ),
                              trailing: Text(
                                presence.estPresent
                                    ? 'Présent'
                                    : 'Absent',
                                style: TextStyle(
                                  color: presence.estPresent
                                      ? Colors.green
                                      : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ] else
              const Expanded(
                child: Center(
                  child: Text('Sélectionnez une classe'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
