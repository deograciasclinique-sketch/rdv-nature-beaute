import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/invite_code.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

/// Lien d'installation du salon (le code est rempli automatiquement chez la cliente).
String salonInstallLink(String code) => '$webAppUrl$installPath?code=$code';

/// Affiche à imprimer ou à partager : QR code + code du salon.
class PosterScreen extends StatefulWidget {
  final J salon;
  const PosterScreen({super.key, required this.salon});
  @override
  State<PosterScreen> createState() => _PosterScreenState();
}

class _PosterScreenState extends State<PosterScreen> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final boundary = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = data!.buffer.asUint8List();
      await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'image/png', name: 'affiche_${widget.salon['code']}.png')],
        text: 'Prenez RDV chez ${widget.salon['name']} : ${salonInstallLink('${widget.salon['code']}')}',
      );
    } catch (e) {
      if (mounted) toast(context, 'Erreur : $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final code = '${widget.salon['code'] ?? ''}';
    final link = salonInstallLink(code);
    return Scaffold(
      appBar: AppBar(title: const Text('Affiche QR code')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Muted('Imprimez cette affiche ou collez-la au miroir : la cliente scanne avec l\'appareil photo de son téléphone, '
            'installe l\'application, et le code de votre salon est déjà rempli.'),
        const SizedBox(height: 12),
        RepaintBoundary(
          key: _key,
          child: Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.border)),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              Container(
                width: double.infinity,
                color: C.primary,
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                child: Column(children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset('assets/icon.png', fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 8),
                  Text('${widget.salon['name']}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                  const Text('Prenez rendez-vous en 1 minute ✨', style: TextStyle(color: C.accent, fontWeight: FontWeight.w700)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(children: [
                  QrImageView(data: link, size: 220, backgroundColor: Colors.white, eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: C.primaryDark)),
                  const SizedBox(height: 6),
                  const Text('📷 Scannez avec l\'appareil photo', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 12),
                  const Text('Code du salon', style: TextStyle(color: C.muted)),
                  Text(code, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 6, color: C.primaryDark)),
                  const SizedBox(height: 8),
                  const Text('Catalogue de modèles · Choix selon votre visage · RDV en ligne',
                      textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(link.replaceFirst('https://', ''), textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: C.muted)),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Btn('↗ Partager / imprimer l\'affiche', onPressed: _share, loading: _busy),
        const Center(child: Muted('Envoyez-la sur WhatsApp ou à un imprimeur.', size: 12)),
      ]),
    );
  }
}
