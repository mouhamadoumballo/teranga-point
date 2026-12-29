import 'package:material_ui/material_ui.dart';

import '../modeles/classe.dart';
import '../modeles/etudiant.dart';
import '../services/messages_erreur.dart';
import '../services/service_base_donnees.dart';
import '../theme.dart';
import 'composants.dart';

/// Ajouter, modifier, supprimer. Sans [classe] : tous les étudiants.
class PageEtudiants extends StatefulWidget {
  final Classe? classe;
  final ServiceBaseDonnees? service;

  const PageEtudiants({super.key, this.classe, this.service});

  @override
  State<PageEtudiants> createState() => _PageEtudiantsState();
}

class _PageEtudiantsState extends State<PageEtudiants> {
  late final _service = widget.service ?? ServiceBaseDonnees();

  List<Classe> _classes = [];
  List<Etudiant> _tousLesEtudiants = [];
  bool _chargement = true;

  List<Etudiant> get _etudiants {
    final classe = widget.classe;
    if (classe == null) return _tousLesEtudiants;
    return _tousLesEtudiants.where((e) => e.classeId == classe.id).toList();
  }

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
    if (!mounted) return;
    setState(() {
      _classes = classes;
      _tousLesEtudiants = etudiants;
      _chargement = false;
    });
  }

  String _nomClasse(String id) =>
      _classes.where((c) => c.id == id).map((c) => c.nom).join();

  /// Sans [etudiant] : ajout. Avec [etudiant] : modification.
  Future<void> _ouvrirFormulaire([Etudiant? etudiant]) async {
    final resultat = await Navigator.push<Etudiant>(
      context,
      MaterialPageRoute<Etudiant>(
        builder: (context) => _FicheEtudiant(
          etudiant: etudiant,
          classeInitialeId: widget.classe?.id ?? _classes.first.id,
          classes: _classes,
          tousLesEtudiants: _tousLesEtudiants,
        ),
      ),
    );
    if (resultat == null) return;

    try {
      await _service.enregistrerEtudiant(resultat);
    } catch (e) {
      _signaler(e);
    }
    await _charger();
  }

  Future<void> _supprimer(Etudiant etudiant) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cet étudiant ?'),
        content: Text(
          '${etudiant.nomComplet} et ses présences seront supprimés '
          'définitivement.',
        ),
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

    try {
      await _service.supprimerEtudiant(etudiant.id);
    } catch (e) {
      _signaler(e);
    }
    await _charger();
  }

  @override
  Widget build(BuildContext context) {
    final classe = widget.classe;
    return Scaffold(
      appBar: AppBar(
        title: Text(classe == null ? 'Étudiants' : 'Étudiants, ${classe.nom}'),
      ),
      body: _construireCorps(),
      bottomNavigationBar: ActionsBas(
        children: [
          FilledButton.icon(
            onPressed: _classes.isEmpty ? null : () => _ouvrirFormulaire(),
            icon: const Icon(Icons.person_add),
            label: const Text('Ajouter un étudiant'),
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
      return const Center(child: Text('Créez d\'abord une classe.'));
    }
    final etudiants = _etudiants;
    if (etudiants.isEmpty) {
      return const Center(child: Text('Aucun étudiant.'));
    }
    return Etroit(
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        itemCount: etudiants.length,
        itemBuilder: (context, index) => LigneGroupe(
          premiere: index == 0,
          derniere: index == etudiants.length - 1,
          child: _ligne(etudiants[index]),
        ),
      ),
    );
  }

  Widget _ligne(Etudiant etudiant) {
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 16, right: 4),
      leading: Initiales(etudiant.nomComplet),
      title: Text(
        etudiant.nomComplet,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        widget.classe == null
            ? '${etudiant.matricule} · ${_nomClasse(etudiant.classeId)}'
            : etudiant.matricule,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Modifier',
            color: context.palette.accent,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _ouvrirFormulaire(etudiant),
          ),
          IconButton(
            tooltip: 'Supprimer',
            color: context.palette.rouge,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _supprimer(etudiant),
          ),
        ],
      ),
    );
  }
}

/// Le même formulaire sert à l'ajout et à la modification.
class _FicheEtudiant extends StatefulWidget {
  final Etudiant? etudiant;
  final String classeInitialeId;
  final List<Classe> classes;
  final List<Etudiant> tousLesEtudiants;

  const _FicheEtudiant({
    required this.etudiant,
    required this.classeInitialeId,
    required this.classes,
    required this.tousLesEtudiants,
  });

  @override
  State<_FicheEtudiant> createState() => _FicheEtudiantState();
}

class _FicheEtudiantState extends State<_FicheEtudiant> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _prenomController;
  late final TextEditingController _nomController;
  late final TextEditingController _matriculeController;
  late final TextEditingController _emailController;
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
    _emailController = TextEditingController(text: etudiant?.email ?? '');
    _classeId = etudiant?.classeId ?? widget.classeInitialeId;
  }

  @override
  void dispose() {
    _prenomController.dispose();
    _nomController.dispose();
    _matriculeController.dispose();
    _emailController.dispose();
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

  String? _validerEmail(String? valeur) {
    final email = (valeur ?? '').trim().toLowerCase();
    if (email.isEmpty) return null;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'E-mail invalide';
    }
    final existe = widget.tousLesEtudiants.any(
      (e) => e.id != widget.etudiant?.id && e.email?.toLowerCase() == email,
    );
    return existe ? 'Cet e-mail est déjà utilisé' : null;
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
        email: _emailController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.etudiant == null ? 'Nouvel étudiant' : 'Modifier l\'étudiant',
        ),
      ),
      body: Etroit(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              spacing: 18,
              children: [
                Champ(
                  nom: 'Prénom',
                  child: TextFormField(
                    controller: _prenomController,
                    textInputAction: TextInputAction.next,
                    validator: _obligatoire,
                  ),
                ),
                Champ(
                  nom: 'Nom',
                  child: TextFormField(
                    controller: _nomController,
                    textInputAction: TextInputAction.next,
                    validator: _obligatoire,
                  ),
                ),
                Champ(
                  nom: 'Matricule',
                  child: TextFormField(
                    controller: _matriculeController,
                    textInputAction: TextInputAction.next,
                    validator: _validerMatricule,
                  ),
                ),
                Champ(
                  nom: 'E-mail (facultatif)',
                  child: TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      helperText: 'Relie la fiche au compte de l\'étudiant',
                    ),
                    validator: _validerEmail,
                  ),
                ),
                Champ(
                  nom: 'Classe',
                  child: DropdownButtonFormField<String>(
                    initialValue: _classeId,
                    isExpanded: true,
                    items: [
                      for (final classe in widget.classes)
                        DropdownMenuItem(
                          value: classe.id,
                          child: Text(classe.nom),
                        ),
                    ],
                    onChanged: (valeur) => _classeId = valeur ?? _classeId,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: ActionsBas(
        children: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(onPressed: _valider, child: const Text('Enregistrer')),
        ],
      ),
    );
  }
}
