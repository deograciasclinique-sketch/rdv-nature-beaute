import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../theme.dart';
import '../utils.dart';
import 'ui.dart';

/// Carte affichée au gérant : le code de son salon, à donner aux clientes.
class SalonCodeCard extends StatelessWidget {
  final J salon;
  const SalonCodeCard({super.key, required this.salon});

  String _message(String code) => '💇🏾‍♀️ ${salon['name']}\n\n'
      'Prenez rendez-vous avec nous sur l\'application $appName.\n'
      '👉 Code de notre salon : *$code*\n\n'
      '1. Installez l\'application ou ouvrez : $webAppUrl\n'
      '2. Créez votre compte (choisissez « Cliente »)\n'
      '3. Saisissez le code $code\n\n'
      'Vous verrez nos modèles, nos prix et nos promotions, et vous réservez en 1 minute !';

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
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Btn('📋 Copier', small: true, kind: BtnKind.outline, onPressed: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (context.mounted) toast(context, 'Code copié ✅');
            }),
          ),
          const SizedBox(width: 8),
          Expanded(child: Btn('↗ Partager', small: true, onPressed: () => Share.share(_message(code)))),
        ]),
        const SizedBox(height: 8),
        Btn('WhatsApp', small: true, kind: BtnKind.success, onPressed: () => openUrl('https://wa.me/?text=${Uri.encodeComponent(_message(code))}')),
      ]),
    );
  }
}
