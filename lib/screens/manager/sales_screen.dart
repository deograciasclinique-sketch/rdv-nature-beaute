import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});
  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  String _type = 'service';
  List<J> _models = [], _products = [], _sales = [];
  J? _item;
  final _free = TextEditingController();
  final _qty = TextEditingController(text: '1');
  final _sold = TextEditingController();
  final _client = TextEditingController();
  String _pay = 'Espèces';
  bool _saving = false;
  final List<StreamSubscription> _subs = [];
  late final DocumentReference<J> _salonRef;

  @override
  void initState() {
    super.initState();
    _salonRef = db.collection('salons').doc(context.read<AppState>().salon!['id']);
    _subs.add(_salonRef.collection('models').snapshots().listen((s) => setState(() => _models = s.docs.map(docMap).toList())));
    _subs.add(_salonRef.collection('products').snapshots().listen((s) => setState(() => _products = s.docs.map(docMap).toList())));
    _listenToday();
  }

  String _day = '';
  StreamSubscription? _salesSub;
  void _listenToday() {
    _day = today();
    _salesSub?.cancel();
    _salesSub = _salonRef.collection('sales').where('date', isEqualTo: _day).snapshots().listen((s) => setState(() {
          _sales = s.docs.map(docMap).toList()
            ..sort((a, b) {
              final ta = (a['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
              final tb = (b['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
              return tb.compareTo(ta);
            });
        }));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _salesSub?.cancel();
    super.dispose();
  }

  int get _q => digitsInt(_qty.text) < 1 ? 1 : digitsInt(_qty.text);
  num get _unit => _item == null ? 0 : numOf(_type == 'service' ? _item!['price'] : _item!['salePrice']);

  void _setType(String t) => setState(() {
        _type = t;
        _item = null;
        _sold.clear();
        _qty.text = '1';
        _free.clear();
      });

  void _choose(J it) => setState(() {
        _item = it;
        _sold.text = '${(_unit * (_type == 'service' ? 1 : _q)).round()}';
      });

  Future<void> _save() async {
    final soldN = digitsInt(_sold.text);
    final label = _item != null ? '${_item!['name']}' : _free.text.trim();
    if (label.isEmpty) { toast(context, 'Choisissez un article ou écrivez son nom.'); return; }
    if (soldN <= 0) { toast(context, 'Entrez le prix réellement payé.'); return; }
    final q = _q;
    if (_type == 'product' && _item != null && numOf(_item!['stock']) < q) {
      final ok = await confirmDialog(context, 'Stock insuffisant', 'Il reste ${numOf(_item!['stock'])} en stock. Enregistrer quand même ?');
      if (!ok) return;
    }
    setState(() => _saving = true);
    try {
      final b = db.batch();
      b.set(_salonRef.collection('sales').doc(), {
        'type': _type,
        'refId': _item?['id'],
        'label': label,
        'qty': _type == 'product' ? q : 1,
        'listPrice': _unit > 0 ? _unit : soldN,
        'soldPrice': soldN,
        'cost': _type == 'product' ? numOf(_item?['buyPrice']) * q : 0,
        'payMode': _pay,
        'clientName': _client.text.trim(),
        'date': today(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (_type == 'product' && _item != null) {
        b.update(_salonRef.collection('products').doc(_item!['id']), {'stock': FieldValue.increment(-q)});
      }
      await b.commit();
      setState(() {
        _item = null;
        _sold.clear();
        _qty.text = '1';
        _client.clear();
        _free.clear();
      });
      if (mounted) toast(context, 'Vente enregistrée ✅');
    } catch (e) {
      if (mounted) toast(context, 'Erreur : $e');
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _remove(J s) async {
    if (!await confirmDialog(context, 'Supprimer cette vente ?', '${s['label']} – ${money(s['soldPrice'])}', ok: 'Supprimer', danger: true)) return;
    final b = db.batch();
    b.delete(_salonRef.collection('sales').doc(s['id']));
    if (s['type'] == 'product' && s['refId'] != null) {
      b.update(_salonRef.collection('products').doc(s['refId']), {'stock': FieldValue.increment(numOf(s['qty'] ?? 1))});
    }
    await b.commit();
  }

  @override
  Widget build(BuildContext context) {
    // Nouveau jour : on recharge les ventes du jour
    if (_day != today()) WidgetsBinding.instance.addPostFrameCallback((_) => _listenToday());

    final list = _type == 'service' ? _models : _products;
    final total = _sales.fold<num>(0, (t, s) => t + numOf(s['soldPrice']));
    final diff = _item == null ? 0 : _unit * (_type == 'product' ? _q : 1) - digitsInt(_sold.text);

    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        SelChip('💇 Prestation', selected: _type == 'service', onTap: () => _setType('service')),
        SelChip('🛍️ Produit', selected: _type == 'product', onTap: () => _setType('product')),
      ]),
      Label(_type == 'service' ? 'Quel modèle ?' : 'Quel produit ?'),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.78,
        children: list.map((it) {
          final on = _item?['id'] == it['id'];
          final price = _type == 'service' ? it['price'] : it['salePrice'];
          return GestureDetector(
            onTap: () => _choose(it),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: on ? C.primary : Colors.transparent, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: PhotoBox(it['photo'] as String?, expand: true)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text('${it['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
                  child: Text('${money(price)}${_type == 'product' ? ' · ${numOf(it['stock'])} st.' : ''}',
                      maxLines: 1, style: const TextStyle(fontSize: 11, color: C.primary)),
                ),
              ]),
            ),
          );
        }).toList(),
      ),
      const SizedBox(height: 10),
      if (_item == null) Field(hint: '…ou écrivez un article hors catalogue', controller: _free),
      if (_type == 'product')
        Field(
          label: 'Quantité',
          controller: _qty,
          keyboard: TextInputType.number,
          onChanged: (_) {
            if (_item != null) setState(() => _sold.text = '${(_unit * _q).round()}');
          },
        ),
      Field(label: 'Prix réellement payé (F)', controller: _sold, keyboard: TextInputType.number, onChanged: (_) => setState(() {})),
      if (diff > 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('Réduction accordée : ${money(diff)}', style: const TextStyle(color: C.warning)),
        ),
      const Label('Paiement'),
      Wrap(children: payModes.map((m) => SelChip(m, selected: _pay == m, onTap: () => setState(() => _pay = m))).toList()),
      Field(label: 'Nom de la cliente (facultatif)', controller: _client),
      Btn('💾 Enregistrer la vente', onPressed: _save, loading: _saving),
      const SizedBox(height: 18),
      Row(children: [
        const Expanded(child: Text("Ventes d'aujourd'hui", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
        Text(money(total), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: C.primary)),
      ]),
      const SizedBox(height: 8),
      ..._sales.map((s) => CardBox(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            onTap: () => _remove(s),
            child: Row(children: [
              Text(s['type'] == 'service' ? '💇' : '🛍️', style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${s['label']}${numOf(s['qty'] ?? 1) > 1 ? ' ×${s['qty']}' : ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  Muted('${s['payMode']}${'${s['clientName'] ?? ''}'.isNotEmpty ? ' · ${s['clientName']}' : ''}', size: 12),
                ]),
              ),
              Text(money(s['soldPrice']), style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
          )),
      if (_sales.isNotEmpty) const Center(child: Muted("Appuyez sur une vente pour la supprimer en cas d'erreur.", size: 11)),
    ]);
  }
}
