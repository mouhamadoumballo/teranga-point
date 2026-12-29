import 'package:material_ui/material_ui.dart';

import '../models/classe.dart';
import '../models/etudiant.dart';
import '../services/storage_service.dart';
import 'students_page.dart';

class PageClasses extends StatefulWidget {
  const PageClasses({super.key});

  @override
  State<PageClasses> createState() => _PageClassesState();
}

class _PageClassesState extends State<PageClasses> {
  final _service = ServiceBaseDonnees();

  List<Classe> _classes = [];
  List<Etudiant> _etudiants = [];
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final classes = await _service.chargerClasses();
    final etudiants = await _service.chargerEtudiants();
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
      builder: (context) => _ClasseFormDialog(
        nomsExistants: _classes.map((c) => c.nom).toList(),
      ),
    );
    if (nom == null) return; // l'enseignant a annulé

    await _service.ajouterClasse(
      Classe(id: ServiceBaseDonnees.nouvelId(), nom: nom),
    );
    await _charger();
  }

  Future<void> _ouvrirClasse(Classe classe) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => PageEtudiants(classe: classe),
      ),
    );
    await _charger(); // au retour, on met à jour le nombre d'étudiants
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Classes')),
      body: _construireCorps(),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'Ajouter une classe',
        onPressed: _chargement ? null : _ajouterClasse,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _construireCorps() {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_classes.isEmpty) {
      return const Center(
        child: Text('Aucune classe. Appuie sur + pour en créer une.'),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88), // place pour le bouton +
      itemCount: _classes.length,
      itemBuilder: (context, index) {
        final classe = _classes[index];
        final nombre = _etudiants.where((e) => e.classeId == classe.id).length;
        return ListTile(
          leading: const Icon(Icons.groups),
          title: Text(classe.nom),
          subtitle: Text(nombre > 1 ? '$nombre étudiants' : '$nombre étudiant'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _ouvrirClasse(classe),
        );
      },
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
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _nomController,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nom de la classe'),
          validator: _validerNom,
          onFieldSubmitted: (_) => _valider(),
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
