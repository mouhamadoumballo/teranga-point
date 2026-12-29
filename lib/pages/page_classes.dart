import 'package:material_ui/material_ui.dart';

import '../modeles/classe.dart';
import '../modeles/etudiant.dart';
import '../modeles/presence.dart' show enNombre;
import '../services/messages_erreur.dart';
import '../services/service_base_donnees.dart';
import '../theme.dart';
import 'composants.dart';
import 'page_etudiants.dart';

class PageClasses extends StatefulWidget {
  final ServiceBaseDonnees? service;

  const PageClasses({super.key, this.service});

  @override
  State<PageClasses> createState() => _PageClassesState();
}

class _PageClassesState extends State<PageClasses> {
  late final _service = widget.service ?? ServiceBaseDonnees();

  List<Classe> _classes = [];
  List<Etudiant> _etudiants = [];
  bool _chargement = true;

  void _signaler(Object erreur) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(messageErreur(erreur))));
  }

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    var classes = <Classe>[];
    var etudiants = <Etudiant>[];
    try {
      classes = await _service.chargerClasses();
      etudiants = await _service.chargerEtudiants();
    } catch (e) {
      _signaler(e);
    }
    if (!mounted) return; // la page a pu être fermée pendant le chargement
    setState(() {
      _classes = classes;
      _etudiants = etudiants;
      _chargement = false;
    });
  }

  Future<void> _ajouterClasse() async {
    final nom = await showDialog<String>(
      context: context,
      builder: (context) =>
          _ClasseFormDialog(nomsExistants: _classes.map((c) => c.nom).toList()),
    );
    if (nom == null) return; // l'enseignant a annulé

    try {
      await _service.ajouterClasse(
        Classe(id: ServiceBaseDonnees.nouvelId(), nom: nom),
      );
    } catch (e) {
      _signaler(e);
    }
    await _charger();
  }

  Future<void> _ouvrirClasse(Classe classe) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => PageEtudiants(classe: classe, service: _service),
      ),
    );
    await _charger(); // au retour, on met à jour le nombre d'étudiants
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Classes')),
      body: _construireCorps(),
      bottomNavigationBar: ActionsBas(
        children: [
          FilledButton.icon(
            onPressed: _chargement ? null : _ajouterClasse,
            icon: const Icon(Icons.add),
            label: const Text('Ajouter une classe'),
          ),
        ],
      ),
    );
  }

  Widget _construireCorps() {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_classes.isEmpty) {
      return const Center(child: Text('Aucune classe. Ajoutez la première.'));
    }
    return Etroit(
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        itemCount: _classes.length,
        itemBuilder: (context, index) {
          final classe = _classes[index];
          final nombre = _etudiants
              .where((e) => e.classeId == classe.id)
              .length;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Carte(
              padding: const EdgeInsets.symmetric(vertical: 4),
              onTap: () => _ouvrirClasse(classe),
              child: ListTile(
                leading: Icon(
                  Icons.groups_outlined,
                  size: 30,
                  color: context.palette.accent,
                ),
                title: Text(
                  classe.nom,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(enNombre(nombre, 'étudiant')),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Formulaire d'ajout. Il renvoie le nom saisi, ou null si on annule.
class _ClasseFormDialog extends StatefulWidget {
  final List<String> nomsExistants;

  const _ClasseFormDialog({required this.nomsExistants});

  @override
  State<_ClasseFormDialog> createState() => _ClasseFormDialogState();
}

class _ClasseFormDialogState extends State<_ClasseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();

  @override
  void dispose() {
    _nomController.dispose();
    super.dispose();
  }

  String? _validerNom(String? valeur) {
    final nom = (valeur ?? '').trim();
    if (nom.isEmpty) return 'Le nom est obligatoire';
    final existe = widget.nomsExistants.any(
      (n) => n.toLowerCase() == nom.toLowerCase(),
    );
    return existe ? 'Cette classe existe déjà' : null;
  }

  void _valider() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, _nomController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nouvelle classe'),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Champ(
          nom: 'Nom de la classe',
          child: TextFormField(
            controller: _nomController,
            autofocus: true,
            validator: _validerNom,
            onFieldSubmitted: (_) => _valider(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _valider, child: const Text('Enregistrer')),
      ],
    );
  }
}
