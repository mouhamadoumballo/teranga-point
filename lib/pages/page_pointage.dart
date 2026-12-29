
import 'package:material_ui/material_ui.dart';
import 'package:teranga_point/pages/historique_pointage.dart';
import '../models/classe.dart';
import '../models/etudiant.dart';
import '../models/presence.dart';
import '../services/storage_services.dart';
import 'tableau_de_bord.dart';

class PagePointage extends StatefulWidget {
  const PagePointage({super.key});

  @override
  State<PagePointage> createState() => _PagePointageState();
}

class _PagePointageState extends State<PagePointage> {
  final ServiceBaseDonnees service = ServiceBaseDonnees();

  List<Classe> classes = [];
  List<Etudiant> etudiants = [];

  String? classeSelectionnee;
  final Map<String, bool> pointages = {};

  bool chargement = true;
  bool enregistrementEnCours = false;

  @override
  void initState() {
    super.initState();
    chargerClasses();
  }

  Future<void> chargerClasses() async {
  await service.ajouterDonneesTest();

  final resultat = await service.chargerClasses();

  if (!mounted) return;

  setState(() {
    classes = resultat;
    chargement = false;
  });
}

  Future<void> chargerEtudiants(String classeId) async {
  final resultat = await service.etudiantsDeLaClasse(classeId);

  final date = DateTime.now();
  final dateAujourdhui =
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  final presences = await service.chargerPresences(
    classeId,
    dateAujourdhui,
  );

  if (!mounted) return;

  setState(() {
    etudiants = resultat;
    pointages.clear();

    // Par défaut, les étudiants sont considérés présents.
    for (final etudiant in etudiants) {
      pointages[etudiant.id] = true;
    }

    // On récupère les statuts déjà enregistrés.
    for (final presence in presences) {
      pointages[presence.etudiantId] = presence.estPresent;
    }
  });
}
  Future<void> enregistrerPointage() async {
  if (classeSelectionnee == null || enregistrementEnCours) return;

  setState(() {
    enregistrementEnCours = true;
  });

  try {
    final maintenant = DateTime.now();
    final date =
        '${maintenant.year}-${maintenant.month.toString().padLeft(2, '0')}-${maintenant.day.toString().padLeft(2, '0')}';

    for (final etudiant in etudiants) {
      final presence = Presence(
        id: '${etudiant.id}_$date',
        etudiantId: etudiant.id,
        classeId: classeSelectionnee!,
        datePointage: date,
        estPresent: pointages[etudiant.id] ?? false,
      );

      await service.enregistrerPresence(presence);
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pointage enregistré avec succès !'),
        backgroundColor: Colors.green,
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Erreur lors de l’enregistrement : $e'),
        backgroundColor: Colors.red,
      ),
    );
  } finally {
    if (mounted) {
      setState(() {
        enregistrementEnCours = false;
      });
    }
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
   appBar: AppBar(
  title: const Text('Système de pointage'),
  backgroundColor: Colors.blue,
  foregroundColor: Colors.white,
  actions: [
    IconButton(
      icon: const Icon(Icons.history),
      tooltip: 'Historique',
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const HistoriquePointage(),
          ),
        );
      },
    ),
    IconButton(
      icon: const Icon(Icons.dashboard),
      tooltip: 'Tableau de bord',
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const TableauDeBord(),
          ),
        );
      },
    ),
  ],
),
      body: chargement
          ? const Center(child: CircularProgressIndicator())
          : Padding(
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
                      return DropdownMenuItem<String>(
                        value: classe.id,
                        child: Text(classe.nom),
                      );
                    }).toList(),
                    onChanged: (valeur) {
                      if (valeur == null) return;

                      setState(() {
                        classeSelectionnee = valeur;
                      });

                      chargerEtudiants(valeur);
                    },
                  ),

                  const SizedBox(height: 20),

                  Expanded(
                    child: etudiants.isEmpty
                        ? const Center(
                            child: Text('Aucun étudiant à afficher'),
                          )
                        : ListView.builder(
                            itemCount: etudiants.length,
                            itemBuilder: (context, index) {
                              final etudiant = etudiants[index];

                              return Card(
                                child: ListTile(
                                  title: Text(etudiant.nomComplet),
                                  subtitle: Text(etudiant.matricule),
                                  trailing: Switch(
                                    value:
                                        pointages[etudiant.id] ?? true,
                                    activeThumbColor: Colors.green,
                                    onChanged: (valeur) {
                                      setState(() {
                                        pointages[etudiant.id] = valeur;
                                      });
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
  onPressed: classeSelectionnee == null ||
          etudiants.isEmpty ||
          enregistrementEnCours
      ? null
      : enregistrerPointage,
  child: enregistrementEnCours
      ? const CircularProgressIndicator(color: Colors.white)
      : const Text('Enregistrer le pointage'),
),
                  ),
                ],
              ),
            ),
    );
  }
}


