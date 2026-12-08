import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';
import '../common/updates_screen.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final salon = context.watch<AppState>().salon!;
    final ok = isSubscribed(salon);
    final until = subscriptionDate(salon);
    final code = salonCode(salon['id']);

    return Scaffold(
      appBar: AppBar(title: const Text('Abonnement')),
      body: StreamBuilder<J>(
        stream: configStream(),
        builder: (c, snap) {
          final cfg = snap.data ?? {};
          final admin = '${cfg['adminWhatsapp'] ?? ''}';
          void notify(int months) => openWhatsApp(
                admin,
                'Bonjour, je suis le salon "${salon['name']}" (code $code). J\'ai payé ${money(subscriptionPrice * months)} '
                'pour $months mois d\'abonnement $appName. Voici la capture du paiement :',
              );
          Widget payLine(String icon, String label, dynamic n) => '${n ?? ''}'.isEmpty
              ? const SizedBox()
              : Text('   $icon $label : $n', style: const TextStyle(fontWeight: FontWeight.w700));

          return ListView(padding: const EdgeInsets.all(16), children: [
            CardBox(
              color: ok ? const Color(0xFFE9F7EF) : const Color(0xFFFDECEA),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(ok ? '✅ Abonnement actif' : '⛔ Abonnement expiré',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: ok ? C.success : C.danger)),
                if (until != null) Text("${ok ? "Valable jusqu'au" : 'Expiré le'} ${frDate(until)}"),
                Text.rich(TextSpan(children: [
                  const TextSpan(text: 'Code de votre salon : ', style: TextStyle(color: C.muted)),
                  TextSpan(text: code, style: const TextStyle(fontWeight: FontWeight.w900)),
                ])),
              ]),
            ),
            CardBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text.rich(TextSpan(children: [
                  TextSpan(text: money(subscriptionPrice), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: C.primary)),
                  const TextSpan(text: ' / mois', style: TextStyle(color: C.muted)),
                ])),
                const SizedBox(height: 6),
                const Text(
                  "✔ Salon visible par toutes les clientes\n✔ Rendez-vous en ligne illimités\n✔ Catalogue de modèles et produits\n"
                  "✔ Bilans jour / semaine / mois\n✔ Promotions affichées en haut de l'accueil",
                  style: TextStyle(height: 1.5),
                ),
              ]),
            ),
            CardBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Comment payer ?', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text("1. Envoyez le montant sur l'un de ces numéros :"),
                payLine('🟠', 'Orange Money', cfg['payOrange']),
                payLine('🔵', 'Moov Money', cfg['payMoov']),
                payLine('🐧', 'Wave', cfg['payWave']),
                const SizedBox(height: 4),
                const Text('2. Appuyez sur un bouton ci-dessous pour envoyer la capture sur WhatsApp.\n'
                    '3. Votre abonnement est activé dès vérification.'),
              ]),
            ),
            Row(children: [
              Expanded(child: Btn('1 mois\n${money(subscriptionPrice)}', onPressed: () => notify(1))),
              const SizedBox(width: 8),
              Expanded(child: Btn('3 mois\n${money(subscriptionPrice * 3)}', kind: BtnKind.accent, onPressed: () => notify(3))),
            ]),
            Btn('12 mois – ${money(subscriptionPrice * 12)}', kind: BtnKind.outline, onPressed: () => notify(12)),
          ]);
        },
      ),
    );
  }
}
