import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../catalogue/catalogue_data.dart';
import '../../catalogue/families.dart';
import '../../catalogue/shared_catalogue.dart' show catalogueCategoryOf;
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';
import 'book_screen.dart';

class SalonDetail extends StatefulWidget {
  final String salonId;

  /// true : affiché directement dans l'accueil de la cliente (sans barre de titre).
  final bool embedded;
  const SalonDetail({super.key, required this.salonId, this.embedded = false});
  @override
  State<SalonDetail> createState() => _SalonDetailState();
}

class _SalonDetailState extends State<SalonDetail> {
  J? _salon;
  List<J> _models = [];
  List<J> _products = [];
  String _tab = 'models';
  String _cat = 'Tout';
  final List<StreamSubscription> _subs = [];

  @override
  void initState() {
    super.initState();
    final ref = db.collection('salons').doc(widget.salonId);
    _subs.add(ref.snapshots().listen((s) => setState(() => _salon = docMap(s))));
    _subs.add(ref.collection('models').snapshots().listen((s) => setState(() {
          _models = s.docs.map(docMap).where((m) => m['active'] != false).toList()
            ..sort((a, b) => '${a['name']}'.compareTo('${b['name']}'));
        })));
    _subs.add(ref.collection('products').snapshots().listen((s) => setState(() {
          _products = s.docs.map(docMap).where((p) => p['active'] != false).toList();
        })));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  String _address(J s) => [s['city'], s['address']].where((e) => e != null && '$e'.isNotEmpty).join(' · ');

  @override
  Widget build(BuildContext context) {
    final s = _salon;
    if (s == null) return const Loading();
    final link = mapsLink(s['location']);
    final closed = ((s['closedDays'] as List?) ?? []).map((d) => joursLongs[(d as num).toInt()]).join(', ');
    // Les modèles du salon rangés par famille (Nappy, Tresses, Nattes…), sinon par catégorie.
    String groupOf(J m) {
      final f = familleOf(CatalogueItem(
        id: '${m['id']}',
        name: '${m['name'] ?? ''}',
        category: catalogueCategoryOf('${m['category'] ?? ''}'),
        photo: '',
        description: '${m['description'] ?? ''}',
        famille: '${m['famille'] ?? ''}',
        salonCategory: '${m['category'] ?? ''}',
      ));
      return f != null ? '${f.emoji} ${f.label}' : '${m['category'] ?? ''}';
    }
    final cats = ['Tout', ...{for (final m in _models) if (groupOf(m).isNotEmpty) groupOf(m)}];
    final shown = _cat == 'Tout' ? _models : _models.where((m) => groupOf(m) == _cat).toList();

    void share() => Share.share('💇🏾‍♀️ ${s['name']}\n${s['description'] ?? ''}\n📍 ${_address(s)}\n'
        '${link != null ? '🗺️ $link\n' : ''}📞 ${s['phone']}\n'
        '${'${s['code'] ?? ''}'.isNotEmpty ? 'Réservez en 1 minute, sans compte : ${salonLink('${s['code']}')}' : 'Réservez sur $webAppUrl'}');

    void book({String? modelId, bool custom = false}) => Navigator.push(
        context, MaterialPageRoute(builder: (_) => BookScreen(salonId: widget.salonId, modelId: modelId, custom: custom)));

    final body = ListView(children: [
        PhotoBox(s['coverPhoto'] as String?, height: 200, width: double.infinity),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s['name']}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            Muted(_address(s)),
            Muted('🕗 ${s['openTime']} – ${s['closeTime']}${closed.isNotEmpty ? '  ·  Fermé : $closed' : ''}'),
            if (s['promoActive'] == true && '${s['promoText'] ?? ''}'.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(14)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('🔥 PROMOTION', style: TextStyle(color: C.accent, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('${s['promoText']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ]),
              ),
            if ('${s['description'] ?? ''}'.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 12), child: Text('${s['description']}', style: const TextStyle(height: 1.4))),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (link != null) Btn('🗺️ Itinéraire', small: true, onPressed: () => openUrl(link)),
              Btn('📞 Appeler', small: true, kind: BtnKind.outline, onPressed: () => callPhone(s['phone'])),
              Btn('WhatsApp', small: true, kind: BtnKind.success, onPressed: () => openWhatsApp(s['whatsapp'] ?? s['phone'])),
              Btn('↗ Partager', small: true, kind: BtnKind.outline, onPressed: share),
            ]),
            const SizedBox(height: 12),
            Btn("📸 J'envoie mon propre modèle", kind: BtnKind.accent, onPressed: () => book(custom: true)),
            const SizedBox(height: 10),
            Row(children: [
              SelChip('Modèles (${_models.length})', selected: _tab == 'models', onTap: () => setState(() => _tab = 'models')),
              SelChip('Produits (${_products.length})', selected: _tab == 'products', onTap: () => setState(() => _tab = 'products')),
            ]),
            if (_tab == 'models') ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: cats.map((c) => SelChip(c, selected: _cat == c, onTap: () => setState(() => _cat = c))).toList()),
              ),
              if (shown.isEmpty) const EmptyState("Ce salon n'a pas encore ajouté de modèles."),
              TwoCols(
                gap: 10,
                children: shown
                    .map((m) => CardBox(
                          margin: EdgeInsets.zero,
                          padding: EdgeInsets.zero,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            GestureDetector(onTap: () => zoomPhoto(context, m['photo']), child: PhotoBox(m['photo'] as String?, aspectRatio: 3 / 4)),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${m['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                                Text(money(m['price']), style: const TextStyle(color: C.primary, fontWeight: FontWeight.w800)),
                                if ('${m['duration'] ?? ''}'.isNotEmpty) Muted('⏱ ${m['duration']}', size: 12),
                                const SizedBox(height: 8),
                                Btn('Réserver', small: true, onPressed: () => book(modelId: m['id'])),
                              ]),
                            ),
                          ]),
                        ))
                    .toList(),
              ),
            ] else ...[
              if (_products.isEmpty) const EmptyState('Aucun produit en vente.'),
              ..._products.map((p) {
                final dispo = numOf(p['stock']) > 0;
                return CardBox(
                  child: Row(children: [
                    PhotoBox(p['photo'] as String?, width: 64, height: 64, radius: 12),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${p['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text(money(p['salePrice']), style: const TextStyle(color: C.primary, fontWeight: FontWeight.w800)),
                        Text(dispo ? 'Disponible au salon' : 'Rupture de stock',
                            style: TextStyle(color: dispo ? C.success : C.danger, fontSize: 12)),
                      ]),
                    ),
                  ]),
                );
              }),
            ],
          ]),
        ),
      ]);
    if (widget.embedded) return body;
    return Scaffold(appBar: AppBar(title: Text('${s['name']}')), body: body);
  }
}
