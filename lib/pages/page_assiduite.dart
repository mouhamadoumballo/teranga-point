import 'package:material_ui/material_ui.dart';

import '../modeles/cours.dart';
import '../modeles/presence.dart';
import '../services/messages_erreur.dart';
import '../services/service_base_donnees.dart';
import '../theme.dart';
import 'composants.dart';

/// Les présences de l'étudiant connecté.
class PageAssiduite extends StatefulWidget {
  final ServiceBaseDonnees? service;

  const PageAssiduite({super.key, this.service});

  @override
  State<PageAssiduite> createState() => _PageAssiduiteState();
}

class _PageAssiduiteState extends State<PageAssiduite> {
  late final Future<List<LigneHistorique>> _lignes =
      (widget.service ?? ServiceBaseDonnees()).monAssiduite();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mon assiduité')),
      body: FutureBuilder<List<LigneHistorique>>(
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
            return const Center(child: Text('Aucun cours pour le moment.'));
          }
          final maintenant = DateTime.now();
          final bilan = Bilan.de(lignes, maintenant);
          return Etroit(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              itemCount: lignes.length + 1,
              itemBuilder: (context, i) => i == 0
                  ? _entete(bilan)
                  : LigneGroupe(
                      premiere: i == 1,
                      derniere: i == lignes.length,
                      child: _ligne(lignes[i - 1], maintenant),
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget _entete(Bilan bilan) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Carte(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Row(
                children: [
                  GrandTaux(bilan.pourcentage, taille: 48),
                  Expanded(
                    child: Text(
                      '${enNombre(bilan.presents, 'présence')}\n'
                      '${enNombre(bilan.absents, 'absence')}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                ],
              ),
              if (bilan.total > 0) BarreTaux(bilan.taux),
              Text(
                'Un cours encore ouvert n\'est pas compté.',
                style: TextStyle(color: context.palette.gris),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 12),
          child: Text('Mes cours', style: styleTitre(19)),
        ),
      ],
    );
  }

  Widget _ligne(LigneHistorique ligne, DateTime maintenant) {
    final present = ligne.presence.estPresent;
    final arrivee = ligne.presence.heureArrivee;
    return ListTile(
      title: Text(
        ligne.cours.titre,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        [
          dateLongue(DateTime.parse(ligne.presence.datePointage)),
          [
            if (ligne.cours.heure.isNotEmpty) ligne.cours.heure,
            if (present && arrivee != null) 'arrivée ${heureMinute(arrivee)}',
          ].join(' · '),
        ].where((texte) => texte.isNotEmpty).join('\n'),
      ),
      trailing: Pastille(
        present: present,
        enCours: ligne.cours.estOuvert(maintenant),
      ),
    );
  }
}
