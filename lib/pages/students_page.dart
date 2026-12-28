import 'package:material_ui/material_ui.dart';

import '../models/classe.dart';
import '../models/etudiant.dart';
import '../services/storage_service.dart';

/// Les étudiants d'une classe : ajouter, modifier, supprimer.
class PageEtudiants extends StatefulWidget {
  final Classe classe;

  const PageEtudiants({super.key, required this.classe});

  @override
  State<PageEtudiants> createState() => _PageEtudiantsState();
}

class _PageEtudiantsState extends State<PageEtudiants> {
  final _service = ServiceBaseDonnees();

  List<Classe> _classes = [];
  List<Etudiant> _tousLesEtudiants = [];
  bool _chargement = true;

  /// Seulement les étudiants de la classe affichée.
  List<Etudiant> get _etudiants =>
      _tousLesEtudiants.where((e) => e.classeId == widget.classe.id).toList();

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final classes = await _service.chargerClasses();
    final etudiants = await _service.chargerEtudiants();
    if (!mounted) return;
    setState(() {
      _classes = classes;
      _tousLesEtudiants = etudiants;
      _chargement = false;
    });
  }

  /// Sans [etudiant] : ajout. Avec [etudiant] : modification.
  Future<void> _ouvrirFormulaire([Etudiant? etudiant]) async {
    final resultat = await showDialog<Etudiant>(
      context: context,
      builder: (context) => _EtudiantFormDialog(
        etudiant: etudiant,
        classeInitialeId: widget.classe.id,
        classes: _classes,
        tousLesEtudiants: _tousLesEtudiants,
      ),
    );
    if (resultat == null) return;

    await _service.enregistrerEtudiant(resultat);
    await _charger();
  }

  Future<void> _supprimer(Etudiant etudiant) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cet étudiant ?'),
        content: Text('${etudiant.nomComplet} sera supprimé définitivement.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    await _service.supprimerEtudiant(etudiant.id);
    await _charger();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Étudiants – ${widget.classe.nom}')),
      body: _construireCorps(),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'Ajouter un étudiant',
        onPressed: _chargement ? null : () => _ouvrirFormulaire(),
        child: const Icon(Icons.person_add),
      ),
    );
  }

  Widget _construireCorps() {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    final etudiants = _etudiants;
    if (etudiants.isEmpty) {
      return const Center(child: Text('Aucun étudiant dans cette classe.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: etudiants.length,
      itemBuilder: (context, index) {
        final etudiant = etudiants[index];
        return ListTile(
          leading: const Icon(Icons.person),
          title: Text(etudiant.nomComplet),
          subtitle: Text(etudiant.matricule),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Modifier',
                icon: const Icon(Icons.edit),
                onPressed: () => _ouvrirFormulaire(etudiant),
              ),
              IconButton(
                tooltip: 'Supprimer',
                icon: const Icon(Icons.delete),
                onPressed: () => _supprimer(etudiant),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Le même formulaire sert à l'ajout et à la modification.
class _EtudiantFormDialog extends StatefulWidget {
  final Etudiant? etudiant;
  final String classeInitialeId;
  final List<Classe> classes;
  final List<Etudiant> tousLesEtudiants;

  const _EtudiantFormDialog({
    required this.etudiant,
    required this.classeInitialeId,
    required this.classes,
    required this.tousLesEtudiants,
  });

  @override
  State<_EtudiantFormDialog> createState() => _EtudiantFormDialogState();
}

class _EtudiantFormDialogState extends State<_EtudiantFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _prenomController;
  late final TextEditingController _nomController;
  late final TextEditingController _matriculeController;
  late String _classeId;

  @override
  void initState() {
    super.initState();
    final etudiant = widget.etudiant; // null si c'est un ajout
    _prenomController = TextEditingController(text: etudiant?.prenom ?? '');
    _nomController = TextEditingController(text: etudiant?.nom ?? '');
    _matriculeController = TextEditingController(
      text: etudiant?.matricule ?? '',
    );
    _classeId = etudiant?.classeId ?? widget.classeInitialeId;
  }

  @override
  void dispose() {
    _prenomController.dispose();
    _nomController.dispose();
    _matriculeController.dispose();
    super.dispose();
  }

  String? _obligatoire(String? valeur) {
    return (valeur ?? '').trim().isEmpty ? 'Champ obligatoire' : null;
  }

  String? _validerMatricule(String? valeur) {
    final erreur = _obligatoire(valeur);
    if (erreur != null) return erreur;

    final matricule = valeur!.trim().toLowerCase();
    // On ignore l'étudiant en cours de modification : il a le droit de
    // garder son propre matricule.
    final existe = widget.tousLesEtudiants.any(
      (e) =>
          e.id != widget.etudiant?.id && e.matricule.toLowerCase() == matricule,
    );
    return existe ? 'Ce matricule est déjà utilisé' : null;
  }

  void _valider() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      Etudiant(
        id: widget.etudiant?.id ?? ServiceBaseDonnees.nouvelId(),
        prenom: _prenomController.text.trim(),
        nom: _nomController.text.trim(),
        matricule: _matriculeController.text.trim(),
        classeId: _classeId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estAjout = widget.etudiant == null;
    return AlertDialog(
      scrollable: true, // évite le débordement quand le clavier s'ouvre
      title: Text(estAjout ? 'Nouvel étudiant' : 'Modifier l\'étudiant'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _prenomController,
              decoration: const InputDecoration(labelText: 'Prénom'),
              validator: _obligatoire,
            ),
            TextFormField(
              controller: _nomController,
              decoration: const InputDecoration(labelText: 'Nom'),
              validator: _obligatoire,
            ),
            TextFormField(
              controller: _matriculeController,
              decoration: const InputDecoration(labelText: 'Matricule'),
              validator: _validerMatricule,
            ),
            DropdownButtonFormField<String>(
              initialValue: _classeId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Classe'),
              items: [
                for (final classe in widget.classes)
                  DropdownMenuItem(value: classe.id, child: Text(classe.nom)),
              ],
              onChanged: (valeur) => _classeId = valeur ?? _classeId,
            ),
          ],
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
