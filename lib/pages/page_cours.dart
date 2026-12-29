import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../modeles/classe.dart';
import '../modeles/cours.dart';
import '../modeles/etudiant.dart';
import '../modeles/presence.dart';
import '../services/messages_erreur.dart';
import '../services/service_base_donnees.dart';
import '../theme.dart';
import 'composants.dart';

/// QR d'un cours ouvert, liste des présents et corrections du professeur.
class PageCours extends StatefulWidget {
  final Cours cours;
  final Classe classe;
  final ServiceBaseDonnees? service;

  /// Horloge remplaçable dans les tests.
  final DateTime Function() maintenant;

  const PageCours({
    super.key,
    required this.cours,
    required this.classe,
    this.service,
    this.maintenant = DateTime.now,
  });

  @override
  State<PageCours> createState() => _PageCoursState();
}

class _PageCoursState extends State<PageCours> {
  late final _service = widget.service ?? ServiceBaseDonnees();
  late Cours _cours = widget.cours;

  List<Etudiant> _etudiants = [];

  /// Dernier état reçu de la base, par étudiant.
  Map<String, Presence> _presences = {};

  /// Corrections du professeur pas encore enregistrées. Gardées à part pour
  /// que l'actualisation ne les efface pas.
  final Map<String, bool> _modifs = {};

  Timer? _horloge;
  late final AppLifecycleListener _cycleDeVie;
  int _ticks = 0;
  bool _chargement = true;
  bool _enregistrement = false;
  bool _ferme = false;

  /// Numéro de la dernière lecture : une réponse plus ancienne est ignorée.
  int _lecture = 0;
  bool _lectureEnCours = false;

  String? _qr;
  String? _erreurQr;
  bool _demandeQr = false;

  /// Heure de la prochaine demande de code. Une heure réelle, pas un compteur :
  /// les minuteurs s'arrêtent quand l'appareil est en veille.
  late DateTime _prochainCode = widget.maintenant();

  bool get _ouvert => _cours.estOuvert(widget.maintenant());

  int get _restant => max(
    0,
    (_prochainCode.difference(widget.maintenant()).inMilliseconds / 1000)
        .ceil(),
  );

  /// La base accepte l'ancien code pendant 10 s : on le cache un peu avant.
  bool get _qrPerime => widget.maintenant().isAfter(
    _prochainCode.add(const Duration(seconds: 8)),
  );

  @override
  void initState() {
    super.initState();
    _horloge = Timer.periodic(const Duration(seconds: 1), (_) => _battre());
    _cycleDeVie = AppLifecycleListener(
      onResume: () {
        _battre();
        _actualiser();
      },
    );
    _actualiser();
    if (_ouvert) _demanderQr();
  }

  @override
  void dispose() {
    _horloge?.cancel();
    _cycleDeVie.dispose();
    super.dispose();
  }

  void _battre() {
    if (_ferme) return;
    _ticks++;
    if (_ticks % 10 == 0 && !_lectureEnCours) _actualiser();
    setState(() {
      if (_qrPerime) _qr = null;
    });
    if (_ouvert && _restant == 0) _demanderQr();
  }

  Future<void> _demanderQr() async {
    if (_demandeQr) return;
    _demandeQr = true;
    try {
      final code = await _service
          .codeQr(_cours.id)
          .timeout(const Duration(seconds: 8));
      if (!mounted) return;
      setState(() {
        _qr = code.contenu;
        _prochainCode = widget.maintenant().add(
          Duration(seconds: code.secondes),
        );
        _erreurQr = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _qr = null;
        _prochainCode = widget.maintenant().add(const Duration(seconds: 5));
        _erreurQr = messageErreur(e);
      });
    } finally {
      _demandeQr = false;
    }
  }

  Future<void> _actualiser() async {
    final numero = ++_lecture;
    _lectureEnCours = true;
    try {
      final lu = await _lire().timeout(const Duration(seconds: 15));
      if (!mounted || _ferme || numero != _lecture) return;
      if (lu == null) {
        _signaler('Ce cours a été annulé.');
        await _fermer();
        return;
      }
      setState(() {
        _cours = lu.cours;
        _etudiants = lu.etudiants;
        _presences = {for (final p in lu.presences) p.etudiantId: p};
        _chargement = false;
      });
    } catch (e) {
      if (!mounted || numero != _lecture) return;
      // Pendant un cours, la zone du QR signale déjà la coupure.
      if (_chargement || !_ouvert) _signaler(messageErreur(e));
      setState(() => _chargement = false);
    } finally {
      if (numero == _lecture) _lectureEnCours = false;
    }
  }

  /// Null si le cours n'existe plus.
  Future<({Cours cours, List<Etudiant> etudiants, List<Presence> presences})?>
  _lire() async {
    final cours = await _service.chargerCours(_cours.id);
    if (cours == null) return null;
    return (
      cours: cours,
      etudiants: await _service.etudiantsDeLaClasse(widget.classe.id),
      presences: await _service.presencesDuCours(_cours.id),
    );
  }

  /// Ferme cette page, et le dialogue ouvert au-dessus s'il y en a un.
  Future<void> _fermer() async {
    if (_ferme) return;
    _ferme = true;
    _horloge?.cancel();
    setState(_modifs.clear);
    final page = ModalRoute.of(context);
    if (page == null || page.isFirst) return;
    final navigation = Navigator.of(context)..popUntil((r) => r == page);
    // Attend que PopScope autorise la sortie.
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) navigation.pop();
  }

  void _signaler(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  bool _enBase(String etudiantId) =>
      _presences[etudiantId]?.estPresent ?? false;

  bool _present(String etudiantId) =>
      _modifs[etudiantId] ?? _enBase(etudiantId);

  void _modifier(String etudiantId, bool present) => setState(() {
    if (present == _enBase(etudiantId)) {
      _modifs.remove(etudiantId);
    } else {
      _modifs[etudiantId] = present;
    }
  });

  Future<bool> _enregistrer() async {
    if (_enregistrement) return false;
    final corrections = [
      for (final MapEntry(key: id, value: present) in _modifs.entries)
        if (present != _enBase(id))
          Presence(
            id: '${id}_${_cours.id}',
            etudiantId: id,
            classeId: widget.classe.id,
            // La date fixée par la base. À défaut, celle de Dakar (UTC).
            datePointage:
                _presences[id]?.datePointage ?? dateIso(_cours.debut.toUtc()),
            estPresent: present,
            coursId: _cours.id,
            heureArrivee: _presences[id]?.heureArrivee,
            modifieParProf: true,
          ),
    ];
    setState(() => _enregistrement = true);
    try {
      await _service.corrigerPresences(corrections);
      if (!mounted) return true;
      setState(() {
        for (final p in corrections) {
          _presences[p.etudiantId] = p;
        }
        _modifs.clear(); // les interrupteurs sont bloqués pendant l'envoi
      });
      await _actualiser(); // rend aussi périmée une lecture déjà partie
      return true;
    } catch (e) {
      _signaler(messageErreur(e));
      return false;
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  Future<bool> _confirmer(String titre, String texte, String action) async {
    final reponse = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titre),
        content: Text(texte),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Retour'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return reponse ?? false;
  }

  Future<void> _terminer() async {
    final accord = await _confirmer(
      'Terminer ce cours ?',
      'Les étudiants ne pourront plus scanner. '
          'Ceux qui n\'ont pas pointé restent absents.',
      'Terminer le cours',
    );
    if (!accord) return;
    if (_modifs.isNotEmpty && !await _enregistrer()) return;
    try {
      await _service.terminerCours(_cours.id);
    } catch (e) {
      _signaler(messageErreur(e));
    }
    await _actualiser();
  }

  Future<void> _annuler() async {
    final accord = await _confirmer(
      'Annuler ce cours ?',
      'Le cours et toutes ses présences seront supprimés définitivement.',
      'Supprimer le cours',
    );
    if (!accord) return;
    try {
      await _service.annulerCours(_cours.id);
      if (mounted) await _fermer();
    } catch (e) {
      _signaler(messageErreur(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final presents = _etudiants.where((e) => _present(e.id)).length;
    return PopScope(
      canPop: _modifs.isEmpty,
      onPopInvokedWithResult: (ferme, _) async {
        if (ferme || _ferme) return;
        final accord = await _confirmer(
          'Quitter sans enregistrer ?',
          'Vos corrections ne sont pas enregistrées.',
          'Quitter',
        );
        if (accord && context.mounted) await _fermer();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('${_cours.titre} · ${widget.classe.nom}'),
          actions: [
            IconButton(
              tooltip: 'Annuler ce cours',
              color: context.palette.rouge,
              icon: const Icon(Icons.delete_outline),
              onPressed: _annuler,
            ),
          ],
        ),
        body: _chargement
            ? const Center(child: CircularProgressIndicator())
            : Etroit(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  children: [
                    if (_ouvert)
                      _zoneQr()
                    else
                      const Carte(
                        child: Text(
                          'Cours terminé',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '$presents présent${presents > 1 ? 's' : ''} / '
                          '${_etudiants.length}',
                          style: styleTitre(24),
                        ),
                        TextButton(
                          onPressed: _enregistrement ? null : _toutPresent,
                          child: const Text('Tout marquer présent'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final (i, etudiant) in _etudiants.indexed)
                      LigneGroupe(
                        premiere: i == 0,
                        derniere: i == _etudiants.length - 1,
                        child: _ligne(etudiant),
                      ),
                  ],
                ),
              ),
        bottomNavigationBar: _chargement ? null : _actions(),
      ),
    );
  }

  Widget _zoneQr() {
    final ecran = MediaQuery.sizeOf(context);
    final cote = (min(ecran.width, ecran.height) * 0.5).clamp(240.0, 480.0);
    final minutes = widget.maintenant().difference(_cours.debut).inMinutes;
    final qr = _qrPerime ? null : _qr;
    return Carte(
      couleur: Couleurs.vert,
      rayon: 24,
      padding: const EdgeInsets.all(20),
      child: DefaultTextStyle.merge(
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white),
        child: Column(
          spacing: 10,
          children: [
            if (qr != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: QrImageView(
                  data: qr,
                  size: cote,
                  backgroundColor: Colors.white,
                ),
              )
            else
              SizedBox.square(
                dimension: cote,
                child: Center(
                  child: _erreurQr == null
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(_erreurQr!, style: const TextStyle(fontSize: 16)),
                ),
              ),
            if (qr != null)
              Text(
                'Change dans $_restant s',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            Text('Ouvert depuis ${minutes ~/ 60} h ${minutes % 60} min'),
          ],
        ),
      ),
    );
  }

  void _toutPresent() {
    for (final e in _etudiants) {
      _modifier(e.id, true);
    }
  }

  Widget _ligne(Etudiant etudiant) {
    final present = _present(etudiant.id);
    final arrivee = _presences[etudiant.id]?.heureArrivee;
    return SwitchListTile(
      title: Text(
        etudiant.nomComplet,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        [
          etudiant.matricule,
          if (present && arrivee != null) 'arrivée ${heureMinute(arrivee)}',
          if (_modifs.containsKey(etudiant.id)) 'non enregistré',
        ].join(' · '),
      ),
      value: present,
      onChanged: _enregistrement
          ? null
          : (valeur) => _modifier(etudiant.id, valeur),
    );
  }

  Widget _actions() {
    return ActionsBas(
      children: [
        if (_ouvert)
          OutlinedButton(
            onPressed: _enregistrement ? null : _terminer,
            child: const Text('Terminer'),
          ),
        FilledButton(
          onPressed: _modifs.isEmpty || _enregistrement ? null : _enregistrer,
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
