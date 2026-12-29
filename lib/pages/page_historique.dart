import 'package:material_ui/material_ui.dart';

import '../modeles/classe.dart';
import '../modeles/presence.dart';
import '../services/messages_erreur.dart';
import '../services/service_base_donnees.dart';
import '../theme.dart';
import 'composants.dart';

class PageHistorique extends StatefulWidget {
  final ServiceBaseDonnees? service;

  const PageHistorique({super.key, this.service});

  @override
  State<PageHistorique> createState() => _PageHistoriqueState();
}

class _PageHistoriqueState extends State<PageHistorique> {
  late final _service = widget.service ?? ServiceBaseDonnees();
  late Future<List<LigneHistorique>> _lignes;
  String? _classeId;
  DateTime? _date;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  void _charger() {
    final date = _date;
    _lignes = _service.historique(
      classeId: _classeId,
      date: date == null ? null : dateIso(date),
    );
  }

  Future<void> _choisirDate() async {
    final choix = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (choix == null || !mounted) return;
    setState(() {
      _date = choix;
      _charger();
    });
  }

  @override
  Widget build(BuildContext context) {
    final date = _date;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        actions: [
          IconButton(
            tooltip: 'Filtrer par date',
            icon: const Icon(Icons.calendar_today),
            onPressed: _choisirDate,
          ),
        ],
      ),
      body: Etroit(
        child: Column(
          children: [
            FiltreClasse(
              service: _service,
              onChanged: (id) => setState(() {
                _classeId = id;
                _charger();
              }),
            ),
            if (date != null)
              InputChip(
                label: Text(dateLongue(date)),
                onDeleted: () => setState(() {
                  _date = null;
                  _charger();
                }),
              ),
            Expanded(
              child: FutureBuilder<List<LigneHistorique>>(
                future: _lignes,
                builder: (context, etat) {
                  if (etat.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (etat.hasError) {
                    return Center(child: Text(messageErreur(etat.error!)));
                  }
                  final lignes = etat.data!;
                  if (lignes.isEmpty) {
                    return const Center(child: Text('Aucun pointage.'));
                  }
                  return _liste(lignes);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Le bilan, puis les étudiants regroupés par cours.
  Widget _liste(List<LigneHistorique> lignes) {
    final maintenant = DateTime.now();
    final parCours = <String, List<LigneHistorique>>{};
    for (final ligne in lignes) {
      parCours.putIfAbsent(ligne.cours.id, () => []).add(ligne);
    }
    final elements = <Widget Function()>[
      () => _bilan(Bilan.de(lignes, maintenant)),
      for (final groupe in parCours.values) ...[
        () => _titreCours(groupe.first),
        for (final (i, ligne) in groupe.indexed)
          () => LigneGroupe(
            premiere: i == 0,
            derniere: i == groupe.length - 1,
            child: _ligne(ligne, maintenant),
          ),
      ],
    ];
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: elements.length,
      itemBuilder: (context, i) => elements[i](),
    );
  }

  Widget _bilan(Bilan bilan) {
    return Carte(
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Taux de présence',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Text(
                  '${enNombre(bilan.presents, 'présent')}, '
                  '${enNombre(bilan.absents, 'absent')}',
                  style: TextStyle(color: context.palette.gris),
                ),
              ],
            ),
          ),
          GrandTaux(bilan.pourcentage, taille: 28),
        ],
      ),
    );
  }

  Widget _titreCours(LigneHistorique ligne) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dateLongue(DateTime.parse(ligne.presence.datePointage)),
            style: styleTitre(19),
          ),
          const SizedBox(height: 2),
          Text(
            [
              ligne.cours.titre,
              if (ligne.cours.heure.isNotEmpty) ligne.cours.heure,
              ligne.classe,
            ].join(' · '),
            style: TextStyle(color: context.palette.gris),
          ),
        ],
      ),
    );
  }

  Widget _ligne(LigneHistorique ligne, DateTime maintenant) {
    return ListTile(
      leading: Initiales(ligne.nomComplet),
      title: Text(
        ligne.nomComplet,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(ligne.matricule),
      trailing: Pastille(
        present: ligne.presence.estPresent,
        enCours: ligne.cours.estOuvert(maintenant),
      ),
    );
  }
}

/// Liste déroulante des classes, partagée avec les statistiques.
class FiltreClasse extends StatefulWidget {
  final ServiceBaseDonnees service;
  final ValueChanged<String?> onChanged;

  const FiltreClasse({
    super.key,
    required this.service,
    required this.onChanged,
  });

  @override
  State<FiltreClasse> createState() => _FiltreClasseState();
}

class _FiltreClasseState extends State<FiltreClasse> {
  late final Future<List<Classe>> _classes = widget.service.chargerClasses();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Classe>>(
      future: _classes,
      builder: (context, etat) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Champ(
            nom: 'Classe',
            child: DropdownButtonFormField<String?>(
              initialValue: null,
              isExpanded: true,
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Toutes les classes'),
                ),
                for (final classe in etat.data ?? const <Classe>[])
                  DropdownMenuItem(value: classe.id, child: Text(classe.nom)),
              ],
              onChanged: widget.onChanged,
            ),
          ),
        );
      },
    );
  }
}
