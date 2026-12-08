import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

// ============================ LISTE DES PRODUITS ============================
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  late final Stream<QuerySnapshot<J>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = db.collection('salons').doc(context.read<AppState>().salon!['id']).collection('products').snapshots();
  }

  void _open([J? p]) => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductForm(product: p)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Produits & stock')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.primary,
        foregroundColor: Colors.white,
        onPressed: () => _open(),
        label: const Text('+ Nouveau produit', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: StreamBuilder<QuerySnapshot<J>>(
        stream: _stream,
        builder: (c, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final items = snap.data!.docs.map(docMap).toList()..sort((a, b) => '${a['name']}'.compareTo('${b['name']}'));
          bool isLow(J p) => numOf(p['stock']) <= numOf(p['alert'] ?? 2);
          final stockValue = items.fold<num>(0, (t, p) => t + numOf(p['stock']) * numOf(p['buyPrice']));
          final low = items.where(isLow).length;
          return ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 90), children: [
            Row(children: [
              Expanded(
                child: CardBox(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Muted("Valeur du stock (prix d'achat)", size: 12),
                    Text(money(stockValue), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CardBox(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Muted('Stock bas', size: 12),
                    Text('$low produit(s)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: low > 0 ? C.danger : C.success)),
                  ]),
                ),
              ),
            ]),
            if (items.isEmpty) const EmptyState('Aucun produit.\nAjoutez les mèches, perruques, crèmes… que vous vendez.'),
            ...items.map((p) {
              final lowP = isLow(p);
              return CardBox(
                onTap: () => _open(p),
                child: Row(children: [
                  PhotoBox(p['photo'] as String?, width: 60, height: 60, radius: 12),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${p['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      Muted('Achat ${money(p['buyPrice'])} · Vente ${money(p['salePrice'])} · Marge ${money(numOf(p['salePrice']) - numOf(p['buyPrice']))}',
                          size: 12),
                    ]),
                  ),
                  SizedBox(
                    width: 56,
                    child: Column(children: [
                      Text('${numOf(p['stock'])}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: lowP ? C.danger : C.text)),
                      Text(lowP ? 'stock bas' : 'en stock', style: TextStyle(fontSize: 10, color: lowP ? C.danger : C.muted)),
                    ]),
                  ),
                ]),
              );
            }),
          ]);
        },
      ),
    );
  }
}

// ============================ FORMULAIRE PRODUIT ============================
class ProductForm extends StatefulWidget {
  final J? product;
  const ProductForm({super.key, this.product});
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  J? get p => widget.product;
  late String? _photo = p?['photo'];
  late final _name = TextEditingController(text: p?['name'] ?? '');
  late final _buy = TextEditingController(text: p?['buyPrice'] != null ? '${numOf(p!['buyPrice']).round()}' : '');
  late final _sale = TextEditingController(text: p?['salePrice'] != null ? '${numOf(p!['salePrice']).round()}' : '');
  final _stock = TextEditingController();
  late final _alert = TextEditingController(text: '${numOf(p?['alert'] ?? 2).round()}');
  final _addQty = TextEditingController();
  late bool _active = p?['active'] != false;
  bool _saving = false;

  CollectionReference<J> get _col => db.collection('salons').doc(context.read<AppState>().salon!['id']).collection('products');

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || digitsInt(_sale.text) <= 0) {
      toast(context, 'Le nom et le prix de vente sont obligatoires.');
      return;
    }
    setState(() => _saving = true);
    final col = _col;
    final data = {
      'photo': _photo,
      'name': _name.text.trim(),
      'buyPrice': digitsInt(_buy.text),
      'salePrice': digitsInt(_sale.text),
      'alert': digitsInt(_alert.text),
      'active': _active,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    try {
      if (p != null) {
        await col.doc(p!['id']).update(data);
      } else {
        await col.add({...data, 'stock': digitsInt(_stock.text), 'createdAt': FieldValue.serverTimestamp()});
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        toast(context, 'Erreur : $e');
        setState(() => _saving = false);
      }
    }
  }

  /// Réapprovisionnement : augmente le stock (le coût d'achat est compté dans le bilan au moment de la vente)
  Future<void> _restock() async {
    final q = digitsInt(_addQty.text);
    if (q <= 0) return;
    await _col.doc(p!['id']).update({'stock': FieldValue.increment(q)});
    if (!mounted) return;
    toast(context, 'Stock mis à jour : +$q ${p!['name']}');
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final col = _col;
    if (!await confirmDialog(context, 'Supprimer ce produit ?', _name.text, ok: 'Supprimer', danger: true)) return;
    await col.doc(p!['id']).delete();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final marge = digitsInt(_sale.text) - digitsInt(_buy.text);
    return Scaffold(
      appBar: AppBar(title: Text(p != null ? 'Modifier le produit' : 'Nouveau produit')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        GestureDetector(
          onTap: () async {
            final x = await askPhoto(context);
            if (x != null) setState(() => _photo = x);
          },
          child: Column(children: [
            PhotoBox(_photo, width: 150, height: 150, radius: 16),
            const SizedBox(height: 8),
            Text('📷 ${_photo != null ? 'Changer la photo' : 'Ajouter une photo'}', style: const TextStyle(color: C.primary, fontWeight: FontWeight.w800)),
          ]),
        ),
        const SizedBox(height: 14),
        Field(label: 'Nom du produit', hint: 'ex : Mèches X-pression', controller: _name),
        Row(children: [
          Expanded(child: Field(label: "Prix d'achat (F)", controller: _buy, keyboard: TextInputType.number, onChanged: (_) => setState(() {}))),
          const SizedBox(width: 10),
          Expanded(child: Field(label: 'Prix de vente (F)', controller: _sale, keyboard: TextInputType.number, onChanged: (_) => setState(() {}))),
        ]),
        if (digitsInt(_sale.text) > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('Marge par article : ${money(marge)}', style: const TextStyle(color: C.success)),
          ),
        Row(children: [
          if (p == null) ...[
            Expanded(child: Field(label: 'Stock de départ', controller: _stock, keyboard: TextInputType.number)),
            const SizedBox(width: 10),
          ],
          Expanded(child: Field(label: 'Alerte stock bas à', controller: _alert, keyboard: TextInputType.number)),
        ]),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: C.primary,
          title: const Text('Visible par les clientes', style: TextStyle(fontWeight: FontWeight.w700)),
          value: _active,
          onChanged: (v) => setState(() => _active = v),
        ),
        Btn('Enregistrer', onPressed: _save, loading: _saving),
        if (p != null) ...[
          const SizedBox(height: 14),
          CardBox(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('📦 Stock actuel : ${numOf(p!['stock'])}', style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Field(hint: 'Quantité reçue', controller: _addQty, keyboard: TextInputType.number)),
                const SizedBox(width: 10),
                Padding(padding: const EdgeInsets.only(top: 6), child: Btn('+ Ajouter au stock', small: true, onPressed: _restock)),
              ]),
            ]),
          ),
          Btn('🗑 Supprimer', kind: BtnKind.outline, onPressed: _delete),
        ],
      ]),
    );
  }
}
