import 'package:material_ui/material_ui.dart';

import '../modeles/classe.dart';
import '../modeles/cours.dart';
import '../services/messages_erreur.dart';
import '../services/service_base_donnees.dart';
import '../theme.dart';
import 'composants.dart';
import 'page_cours.dart';
import 'page_historique.dart';
import 'page_statistiques.dart';

/// Choix de la classe, ouverture d'un cours et cours du jour.
class PagePointage extends StatefulWidget {
  final ServiceBaseDonnees? service;

  const PagePointage({super.key, this.service});

  @override
  State<PagePointage> createState() => _PagePointageState();
}

class _PagePointageState extends State<PagePointage> {
  late final _service = widget.service ?? ServiceBaseDonnees();
  final _matiere = TextEditingController();

  List<Classe> _classes = [];
  List<String> _matieres = [];
  List<ResumeCours> _cours = [];
  Classe? _classe;
  bool _chargement = true;
  bool _ouverture = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _matiere.dispose();
    super.dispose();
  }

  void _signaler(Object erreur) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(messageErreur(erreur))));
  }

  Future<void> _charger() async {
    var classes = <Classe>[];
    var matieres = <String>[];
    try {
      classes = await _service.chargerClasses();
      matieres = await _service.chargerMatieres();
    } catch (e) {
      _signaler(e);
    }
    if (!mounted) return;
    setState(() {
      _classes = classes;
      _matieres = matieres;
      _chargement = false;
    });
  }

  Future<void> _chargerCours(Classe classe) async {
    try {
      final cours = await _service.coursDuJour(classe.id);
      // L'utilisateur a pu changer de classe pendant le chargement.
      if (!mounted || classe != _classe) return;
      setState(() => _cours = cours);
    } catch (e) {
      _signaler(e);
    }
  }

  Future<void> _ouvrirCours(Classe classe) async {
    if (_ouverture) return;
    setState(() => _ouverture = true);
    try {
      final cours = await _service.ouvrirCours(classe.id, _matiere.text.trim());
      if (!mounted) return;
      _matiere.clear();
      setState(() => _ouverture = false);
      await _afficher(cours, classe);
    } catch (e) {
      _signaler(e);
      if (mounted) setState(() => _ouverture = false);
    }
  }

  Future<void> _afficher(Cours cours, Classe classe) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) =>
            PageCours(cours: cours, classe: classe, service: _service),
      ),
    );
    await _chargerCours(classe);
  }

  void _ouvrirPage(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (context) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final classe = _classe;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pointage'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Historique',
            onPressed: () => _ouvrirPage(PageHistorique(service: _service)),
          ),
          IconButton(
            icon: const Icon(Icons.dashboard),
            tooltip: 'Statistiques',
            onPressed: () => _ouvrirPage(PageStatistiques(service: _service)),
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : Etroit(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Champ(
                    nom: 'Classe',
                    child: DropdownButtonFormField<Classe>(
                      initialValue: classe,
                      isExpanded: true,
                      hint: const Text('Choisir une classe'),
                      items: [
                        for (final c in _classes)
                          DropdownMenuItem(value: c, child: Text(c.nom)),
                      ],
                      onChanged: (valeur) {
                        if (valeur == null) return;
                        setState(() {
                          _classe = valeur;
                          _cours = [];
                        });
                        _chargerCours(valeur);
                      },
                    ),
                  ),
                  if (classe != null) ..._contenu(classe),
                ],
              ),
            ),
    );
  }

  List<Widget> _contenu(Classe classe) {
    final maintenant = DateTime.now();
    final ouvert = _cours
        .where((r) => r.cours.estOuvert(maintenant))
        .map((r) => r.cours)
        .firstOrNull;
    return [
      const SizedBox(height: 24),
      if (ouvert == null) ...[
        Champ(
          nom: 'Matière (facultatif)',
          child: TextField(controller: _matiere),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final matiere in _matieres)
              ActionChip(
                label: Text(matiere),
                onPressed: () => _matiere.text = matiere,
              ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _ouverture ? null : () => _ouvrirCours(classe),
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Ouvrir le pointage'),
        ),
      ] else
        FilledButton.icon(
          onPressed: () => _afficher(ouvert, classe),
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Reprendre le pointage en cours'),
        ),
      Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 12),
        child: Text('Cours d\'aujourd\'hui', style: styleTitre(19)),
      ),
      if (_cours.isEmpty) const Text('Aucun cours aujourd\'hui.'),
      for (final (:cours, :presents, :total) in _cours)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Carte(
            padding: EdgeInsets.zero,
            onTap: () => _afficher(cours, classe),
            child: ListTile(
              title: Text(
                cours.titre,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                [
                  if (cours.heure.isNotEmpty) cours.heure,
                  cours.estOuvert(maintenant) ? 'ouvert' : 'terminé',
                ].join(' · '),
              ),
              trailing: Text(
                '$presents/$total',
                semanticsLabel: '$presents présents sur $total',
                style: styleTitre(22, couleur: context.palette.encre),
              ),
            ),
          ),
        ),
    ];
  }
}
