import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../screens/manager/poster_screen.dart';
import '../theme.dart';
import '../utils.dart';
import 'ui.dart';

/// Carte affichée au gérant : le code de son salon, à donner aux clientes.
class SalonCodeCard extends StatelessWidget {
  final J salon;
  const SalonCodeCard({super.key, required this.salon});

  String _message(String code) => '💇🏾‍♀️ ${salon['name']}\n\n'
      'Choisissez votre modèle et réservez votre heure en 1 minute, sans créer de compte :\n'
      '👉 ${salonLink(code)}\n\n'
      'Vous voyez nos modèles avec les prix et nos promotions. Fini l\'attente au salon !\n\n'
      'Pour installer l\'application sur votre téléphone (facultatif) : ${salonInstallLink(code)}';

  @override
  Widget build(BuildContext context) {
    final code = salon['code'] as String?;
    if (code == null || code.isEmpty) {
      return const CardBox(child: Muted('🔑 Création du code de votre salon…'));
    }
    return CardBox(
      color: C.pink,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('🔑 Code de votre salon', style: TextStyle(fontWeight: FontWeight.w800, color: C.primary)),
        const SizedBox(height: 4),
        SelectableText(code,
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 6, color: C.primaryDark)),
        const Muted('Donnez ce code à vos clientes : en le saisissant, elles arrivent directement sur VOTRE salon, et sur aucun autre.',
            size: 12),
        const SizedBox(height: 12),
        const Text('🔗 Votre lien de réservation', style: TextStyle(fontWeight: FontWeight.w800, color: C.primary)),
        const SizedBox(height: 4),
        SelectableText(salonLink(code), style: const TextStyle(fontWeight: FontWeight.w700, color: C.text)),
        const Muted('À coller dans votre statut WhatsApp et sur votre page Facebook : la cliente clique, choisit son modèle et réserve, sans compte.',
            size: 12),
        const SizedBox(height: 10),
        Center(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: QrImageView(data: salonLink(code), version: QrVersions.auto, size: 170, backgroundColor: Colors.white),
          ),
        ),
        const Center(child: Muted('QR code de votre salon : à imprimer pour la vitrine et le miroir.', size: 12)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Btn('📋 Copier le lien', small: true, kind: BtnKind.outline, onPressed: () async {
              await Clipboard.setData(ClipboardData(text: salonLink(code)));
              if (context.mounted) toast(context, 'Lien copié ✅');
            }),
          ),
          const SizedBox(width: 8),
          Expanded(child: Btn('↗ Partager', small: true, onPressed: () => Share.share(_message(code)))),
        ]),
        const SizedBox(height: 8),
        Btn('WhatsApp', small: true, kind: BtnKind.success, onPressed: () => openUrl('https://wa.me/?text=${Uri.encodeComponent(_message(code))}')),
        const SizedBox(height: 8),
        Btn('🖨️ Affiche QR code à imprimer', small: true, kind: BtnKind.accent,
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PosterScreen(salon: salon)))),
      ]),
    );
  }
}
