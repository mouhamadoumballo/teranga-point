import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../modeles/resultat_scan.dart';
import '../services/messages_erreur.dart';
import '../services/service_base_donnees.dart';
import '../theme.dart';
import 'composants.dart';
import 'page_assiduite.dart';

/// L'étudiant scanne le QR affiché par le professeur.
class PageScan extends StatefulWidget {
  final ServiceBaseDonnees? service;

  /// Remplace la caméra dans les tests.
  final Widget Function(void Function(String) surCode)? lecteur;

  const PageScan({super.key, this.service, this.lecteur});

  @override
  State<PageScan> createState() => _PageScanState();
}

class _PageScanState extends State<PageScan> {
  late final _service = widget.service ?? ServiceBaseDonnees();
  bool _envoi = false;
  String? _message;
  bool _reussi = false;

  /// Change pour recréer la caméra, après l'autorisation par exemple.
  int _essaiCamera = 0;

  Future<void> _traiter(String contenu) async {
    // La caméra lit le même QR sur plusieurs images : un seul envoi.
    if (_envoi || _message != null) return;
    setState(() => _envoi = true);
    String message;
    var reussi = false;
    try {
      final (resultat, heure) = await _service
          .pointerQr(contenu)
          .timeout(const Duration(seconds: 15));
      message = messageScan(resultat, heure);
      reussi =
          resultat == ResultatScan.ok || resultat == ResultatScan.dejaPresent;
    } catch (e) {
      message = messageErreur(e);
    }
    if (!mounted) return;
    setState(() {
      _envoi = false;
      _message = message;
      _reussi = reussi;
    });
  }

  Widget _camera() {
    final lecteur = widget.lecteur;
    if (lecteur != null) return lecteur(_traiter);
    return _Camera(
      key: ValueKey(_essaiCamera),
      surCode: _traiter,
      surReessai: () => setState(() => _essaiCamera++),
    );
  }

  @override
  Widget build(BuildContext context) {
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final message = _message;
    final p = context.palette;
    final fond = !android
        ? p.fond
        : message == null
        ? Couleurs.nuit
        : _reussi
        ? Couleurs.vert
        : p.fond;
    final encre = fond == p.fond ? p.encre : Colors.white;
    return Scaffold(
      backgroundColor: fond,
      appBar: AppBar(
        backgroundColor: fond,
        foregroundColor: encre,
        title: Text('Scanner le QR', style: styleTitre(24, couleur: encre)),
      ),
      body: !android
          ? const Center(child: Text('Utilisez votre téléphone pour scanner'))
          : _envoi
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : message == null
          ? _camera()
          : _resultat(message, encre),
    );
  }

  Widget _resultat(String message, Color encre) {
    return SafeArea(
      child: Etroit(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    spacing: 28,
                    children: [
                      CircleAvatar(
                        radius: 64,
                        backgroundColor: _reussi
                            ? Couleurs.jaune
                            : context.palette.rougePale,
                        child: Icon(
                          _reussi ? Icons.check : Icons.close,
                          size: 80,
                          color: _reussi
                              ? Couleurs.encre
                              : context.palette.rouge,
                        ),
                      ),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          message,
                          textAlign: TextAlign.center,
                          style: styleTitre(28, couleur: encre),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: _reussi
                    ? [
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Couleurs.vert,
                          ),
                          onPressed: () => Navigator.maybePop(context),
                          child: const Text('Fermer'),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute<void>(
                              builder: (context) =>
                                  PageAssiduite(service: widget.service),
                            ),
                          ),
                          child: const Text('Voir mon assiduité'),
                        ),
                      ]
                    : [
                        FilledButton(
                          onPressed: () => setState(() => _message = null),
                          child: const Text('Scanner à nouveau'),
                        ),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Camera extends StatefulWidget {
  final void Function(String) surCode;
  final VoidCallback surReessai;

  const _Camera({super.key, required this.surCode, required this.surReessai});

  @override
  State<_Camera> createState() => _CameraState();
}

class _CameraState extends State<_Camera> {
  final _controleur = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      controller: _controleur,
      onDetect: (capture) {
        final contenu = capture.barcodes.firstOrNull?.rawValue;
        if (contenu != null) widget.surCode(contenu);
      },
      overlayBuilder: (context, _) => const _Viseur(),
      errorBuilder: (context, erreur) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              Text(
                erreur.errorCode == MobileScannerErrorCode.permissionDenied
                    ? 'Autorisez l\'appareil photo dans les réglages du '
                          'téléphone.'
                    : 'L\'appareil photo n\'est pas disponible.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
              FilledButton(
                onPressed: widget.surReessai,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cadre et consigne posés sur l'image de la caméra.
class _Viseur extends StatelessWidget {
  const _Viseur();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          spacing: 32,
          children: [
            Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Couleurs.jaune, width: 5),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Couleurs.nuit.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Placez le QR du professeur dans le cadre.\n'
                'La lecture est automatique.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
