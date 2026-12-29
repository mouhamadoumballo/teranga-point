import 'package:material_ui/material_ui.dart';

import '../modeles/presence.dart';
import '../services/messages_erreur.dart';
import '../services/service_base_donnees.dart';
import '../theme.dart';
import 'composants.dart';
import 'page_historique.dart' show FiltreClasse;

/// Les chiffres du jour (toutes les classes), sans les cours encore ouverts.
typedef _Jour = ({int classes, int etudiants, Bilan bilan});

class PageStatistiques extends StatefulWidget {
  final ServiceBaseDonnees? service;

  const PageStatistiques({super.key, this.service});

  @override
  State<PageStatistiques> createState() => _PageStatistiquesState();
}

class _PageStatistiquesState extends State<PageStatistiques> {
  late final _service = widget.service ?? ServiceBaseDonnees();
  String? _classeId;
  late Future<(_Jour, List<StatEtudiant>)> _donnees = _charger();

  Future<(_Jour, List<StatEtudiant>)> _charger() async {
    final classes = await _service.chargerClasses();
    final etudiants = await _service.chargerEtudiants();
    final maintenant = DateTime.now();
    final lignes = await _service.historique(date: dateIso(maintenant));
    final bilan = await _service.statistiques(classeId: _classeId);
    return (
      (
        classes: classes.length,
        etudiants: etudiants.length,
        bilan: Bilan.de(lignes, maintenant),
      ),
      bilan,
    );
  }

  static String _pourcent(double taux) => '${(taux * 100).round()} %';

  Widget _nombre(String titre, int valeur, Color couleur) {
    return Expanded(
      child: Carte(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$valeur', style: styleTitre(30, couleur: couleur)),
            Text(titre, style: TextStyle(color: context.palette.gris)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistiques')),
      body: Etroit(
        child: Column(
          children: [
            FiltreClasse(
              service: _service,
              onChanged: (id) => setState(() {
                _classeId = id;
                _donnees = _charger();
              }),
            ),
            Expanded(
              child: FutureBuilder<(_Jour, List<StatEtudiant>)>(
                future: _donnees,
                builder: (context, etat) {
                  if (etat.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (etat.hasError) {
                    return Center(child: Text(messageErreur(etat.error!)));
                  }
                  final (jour, bilan) = etat.data!;
                  return _contenu(jour, bilan);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contenu(_Jour jour, List<StatEtudiant> bilan) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Carte(
          couleur: Couleurs.vert,
          rayon: 20,
          padding: const EdgeInsets.all(20),
          child: Row(
            spacing: 12,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Taux de présence du jour',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Toutes les classes',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              GrandTaux(
                jour.bilan.pourcentage,
                taille: 48,
                couleur: Colors.white,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          spacing: 12,
          children: [
            _nombre(
              'Présents ce jour',
              jour.bilan.presents,
              context.palette.accent,
            ),
            _nombre(
              'Absents ce jour',
              jour.bilan.absents,
              context.palette.rouge,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          spacing: 12,
          children: [
            _nombre('Étudiants', jour.etudiants, context.palette.encre),
            _nombre('Classes', jour.classes, context.palette.encre),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 12),
          child: Text('Bilan par étudiant', style: styleTitre(19)),
        ),
        if (bilan.isEmpty) const Text('Aucun étudiant.'),
        for (final (i, s) in bilan.indexed)
          LigneGroupe(
            premiere: i == 0,
            derniere: i == bilan.length - 1,
            child: _ligne(s),
          ),
      ],
    );
  }

  Widget _ligne(StatEtudiant s) {
    final taux = s.taux;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  s.nomComplet,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                taux == null ? '—' : _pourcent(taux),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Text(
            '${s.matricule} · ${s.absents} abs. sur ${s.total} cours',
            style: TextStyle(color: context.palette.gris),
          ),
          if (taux != null) BarreTaux(taux),
        ],
      ),
    );
  }
}
