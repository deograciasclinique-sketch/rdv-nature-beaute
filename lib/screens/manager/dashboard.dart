import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/salon_code_card.dart';
import '../../widgets/ui.dart';
import 'clients_screen.dart';
import 'expenses_screen.dart';
import 'subscription_screen.dart';

class Dashboard extends StatefulWidget {
  final void Function(int tab) onTab;
  const Dashboard({super.key, required this.onTab});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  String _kind = 'day';
  int _offset = 0;
  List<J> _sales = [];
  List<J> _expenses = [];
  int _pending = 0;
  StreamSubscription? _s1, _s2, _s3;
  late String _salonId;

  @override
  void initState() {
    super.initState();
    final st = context.read<AppState>();
    _salonId = st.salon!['id'];
    _s3 = db
        .collection('appointments')
        .where('salonOwnerId', isEqualTo: st.user!.uid)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen((s) => setState(() => _pending = s.size));
    _subscribe();
  }

  void _subscribe() {
    _s1?.cancel();
    _s2?.cancel();
    final r = periodRange(_kind, _offset);
    final ref = db.collection('salons').doc(_salonId);
    _s1 = ref
        .collection('sales')
        .where('date', isGreaterThanOrEqualTo: r.start)
        .where('date', isLessThanOrEqualTo: r.end)
        .snapshots()
        .listen((s) => setState(() => _sales = s.docs.map((d) => d.data()).toList()));
    _s2 = ref
        .collection('expenses')
        .where('date', isGreaterThanOrEqualTo: r.start)
        .where('date', isLessThanOrEqualTo: r.end)
        .snapshots()
        .listen((s) => setState(() => _expenses = s.docs.map((d) => d.data()).toList()));
  }

  @override
  void dispose() {
    _s1?.cancel();
    _s2?.cancel();
    _s3?.cancel();
    super.dispose();
  }

  void _setPeriod(String kind, int offset) {
    setState(() { _kind = kind; _offset = offset; _sales = []; _expenses = []; });
    _subscribe();
  }

  @override
  Widget build(BuildContext context) {
    final salon = context.watch<AppState>().salon!;
    final range = periodRange(_kind, _offset);

    num sum(Iterable<J> l, String k) => l.fold<num>(0, (t, x) => t + numOf(x[k]));
    final services = _sales.where((s) => s['type'] == 'service').toList();
    final prods = _sales.where((s) => s['type'] == 'product').toList();
    final serviceRev = sum(services, 'soldPrice');
    final productRev = sum(prods, 'soldPrice');
    final productCost = sum(prods, 'cost');
    final exp = sum(_expenses, 'amount');
    final total = serviceRev + productRev;
    final net = total - productCost - exp;
    final nbProducts = prods.fold<num>(0, (t, x) => t + numOf(x['qty'] ?? 1));
    final discount = _sales.fold<num>(0, (t, x) {
      final d = numOf(x['listPrice']) * numOf(x['qty'] ?? 1) - numOf(x['soldPrice']);
      return t + (d > 0 ? d : 0);
    });
    final byPay = <String, num>{};
    for (final x in _sales) {
      final k = '${x['payMode'] ?? 'Espèces'}';
      byPay[k] = (byPay[k] ?? 0) + numOf(x['soldPrice']);
    }
    final top = <String, (int, num)>{};
    for (final x in services) {
      final k = '${x['label']}';
      final cur = top[k] ?? (0, 0);
      top[k] = (cur.$1 + 1, cur.$2 + numOf(x['soldPrice']));
    }
    final topList = top.entries.toList()..sort((a, b) => b.value.$2.compareTo(a.value.$2));

    final ok = isSubscribed(salon);
    final until = subscriptionDate(salon);
    final daysLeft = until == null ? 0 : until.difference(DateTime.now()).inHours ~/ 24 + 1;

    void openSub() => Navigator.push(context, MaterialPageRoute(builder: (_) => const SubscriptionScreen()));

    void shareReport() => Share.share('📊 BILAN – ${salon['name']}\n${range.label}\n\n'
        '💇 Prestations (${services.length}) : ${money(serviceRev)}\n'
        '🛍️ Produits vendus ($nbProducts) : ${money(productRev)}\n'
        '= Recette totale : ${money(total)}\n\n'
        "− Coût d'achat produits : ${money(productCost)}\n"
        '− Dépenses : ${money(exp)}\n'
        '✅ BÉNÉFICE NET : ${money(net)}\n\n'
        'Réductions accordées : ${money(discount)}\n'
        '${byPay.entries.map((e) => '• ${e.key} : ${money(e.value)}').join('\n')}');

    Widget row(String a, String b) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [Expanded(child: Text(a)), Text(b, style: const TextStyle(fontWeight: FontWeight.w700))]),
        );

    return ListView(padding: const EdgeInsets.all(16), children: [
      if (!ok)
        CardBox(
          color: const Color(0xFFFDECEA),
          onTap: openSub,
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('⚠️ Abonnement expiré', style: TextStyle(color: C.danger, fontWeight: FontWeight.w800)),
            Text("Vos clientes ne peuvent plus réserver chez vous. Touchez ici pour renouveler."),
          ]),
        )
      else if (daysLeft <= 5)
        CardBox(
          color: const Color(0xFFFEF5E7),
          onTap: openSub,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('⏳ Abonnement : plus que $daysLeft jour(s)', style: const TextStyle(color: C.warning, fontWeight: FontWeight.w800)),
            const Text('Touchez ici pour renouveler.'),
          ]),
        ),
      if (_pending > 0)
        CardBox(
          color: C.primary,
          onTap: () => widget.onTab(1),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('🔔 $_pending nouvelle(s) demande(s) de rendez-vous',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
            const Text('Touchez pour confirmer', style: TextStyle(color: Color(0xFFF3D3E6))),
          ]),
        ),
      Text('${salon['name']}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      SalonCodeCard(salon: salon),
      ClientsCard(salon: salon),
      const Muted('Bilan de votre salon'),
      const SizedBox(height: 10),
      Row(children: [
        for (final k in const [('day', 'Jour'), ('week', 'Semaine'), ('month', 'Mois')])
          SelChip(k.$2, selected: _kind == k.$1, onTap: () => _setPeriod(k.$1, 0)),
      ]),
      Row(children: [
        IconButton(onPressed: () => _setPeriod(_kind, _offset - 1), icon: const Icon(Icons.chevron_left, color: C.primary, size: 30)),
        Expanded(child: Text(range.label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
        IconButton(
          onPressed: _offset >= 0 ? null : () => _setPeriod(_kind, _offset + 1),
          icon: Icon(Icons.chevron_right, color: _offset >= 0 ? C.border : C.primary, size: 30),
        ),
      ]),
      Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Bénéfice net', style: TextStyle(color: Color(0xFFF3D3E6))),
          Text(money(net), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
          Text('Recette totale : ${money(total)}', style: const TextStyle(color: Color(0xFFF3D3E6))),
        ]),
      ),
      TwoCols(children: [
        StatBox('Prestations (${services.length} clientes)', money(serviceRev), color: C.primary),
        StatBox('Produits vendus ($nbProducts)', money(productRev), color: C.primary),
        StatBox("Coût d'achat des produits", money(productCost), color: C.danger),
        StatBox('Dépenses', money(exp), color: C.danger),
        StatBox('Réductions accordées', money(discount), color: C.warning),
        StatBox('Panier moyen', money(services.isEmpty ? 0 : serviceRev / services.length)),
      ]),
      if (byPay.isNotEmpty)
        CardBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('💰 Par mode de paiement', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            ...byPay.entries.map((e) => row(e.key, money(e.value))),
          ]),
        ),
      if (topList.isNotEmpty)
        CardBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('🏆 Modèles les plus demandés', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            for (var i = 0; i < topList.length && i < 5; i++)
              row('${i + 1}. ${topList[i].key} (${topList[i].value.$1}×)', money(topList[i].value.$2)),
          ]),
        ),
      Row(children: [
        Expanded(child: Btn('+ Vente', onPressed: () => widget.onTab(3))),
        const SizedBox(width: 8),
        Expanded(
          child: Btn('+ Dépense',
              kind: BtnKind.outline, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesScreen()))),
        ),
      ]),
      Btn('📤 Envoyer le bilan (WhatsApp…)', kind: BtnKind.accent, onPressed: shareReport),
      Center(child: Muted('Mis à jour en direct · ${prettyDate(today())}', size: 11)),
    ]);
  }
}
