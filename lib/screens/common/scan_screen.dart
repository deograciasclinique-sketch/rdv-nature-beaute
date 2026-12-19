import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../services/salon_code.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';

/// Scanne le QR code d'un salon et renvoie son code à 6 caractères (ou null).
/// Le QR peut contenir un lien (…?code=K7M2QX), « RDV-K7M2QX » ou le code seul.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _controller = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  bool _done = false;

  /// Extrait un code de salon d'un texte scanné.
  String? _extract(String raw) {
    final s = raw.trim();
    // 1) un lien avec ?code=XXXXXX
    final uri = Uri.tryParse(s);
    final q = uri?.queryParameters['code'];
    if (q != null && normalizeCode(q).length == codeLength) return normalizeCode(q);
    // 2) « RDV-XXXXXX »
    final m = RegExp(r'RDV-([A-Z0-9]{6})').firstMatch(s.toUpperCase());
    if (m != null) return m.group(1);
    // 3) le code seul
    final n = normalizeCode(s);
    if (n.length == codeLength) return n;
    return null;
  }

  void _onDetect(BarcodeCapture cap) {
    if (_done) return;
    for (final b in cap.barcodes) {
      final code = _extract(b.rawValue ?? '');
      if (code != null) {
        _done = true;
        Navigator.pop(context, code);
        return;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scanner le QR du salon'),
        actions: [
          IconButton(onPressed: () => _controller.toggleTorch(), icon: const Icon(Icons.flash_on_rounded)),
        ],
      ),
      body: Stack(children: [
        MobileScanner(controller: _controller, onDetect: _onDetect, errorBuilder: (c, e, _) => _error(e)),
        // cadre de visée
        Center(
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 3),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        const Align(
          alignment: Alignment(0, 0.72),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 30),
            child: Text(
              'Placez le QR code du salon dans le cadre',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _error(MobileScannerException e) => Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.no_photography_rounded, color: Colors.white54, size: 48),
            const SizedBox(height: 12),
            const Text(
              "Impossible d'ouvrir l'appareil photo.\nAutorisez la caméra, ou saisissez le code à la main.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, height: 1.4),
            ),
            const SizedBox(height: 16),
            Btn('Retour', kind: BtnKind.outline, onPressed: () => Navigator.pop(context)),
          ]),
        ),
      );
}
