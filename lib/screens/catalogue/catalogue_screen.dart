import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../catalogue/catalogue_data.dart';
import '../../catalogue/face_shapes.dart';
import '../../catalogue/shared_catalogue.dart';
import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';
import '../client/book_screen.dart';
import '../client/client_shell.dart' show JoinSalon;
import '../guest_shell.dart';
import 'face_shape_screen.dart';
import 'makeup_tryon_screen.dart';

/// Catalogue général : visible dès l'ouverture de l'APK, même sans compte.
class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({super.key});
  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  List<CatalogueItem>? _items;
  String? _face;
  Set<String> _favs = {};
  String _cat = 'Tout';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Modèles des salons validés d'abord (nouveautés), puis le catalogue de l'APK.
    final items = [...await loadSharedApproved(), ...await loadCatalogue()];
    final face = await getFaceShape();
    final favs = await getFavorites();
    if (mounted) setState(() { _items = items; _face = face; _favs = favs; });
  }

  Future<void> _pickFace() async {
    final r = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => FaceShapeScreen(current: _face)));
    if (r != null && mounted) setState(() => _face = r.isEmpty ? null : r);
  }

  Future<void> _openItem(CatalogueItem it) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => CatalogueItemScreen(item: it, face: _face)));
    final favs = await getFavorites();
    if (mounted) setState(() => _favs = favs);
  }

  Widget _card(CatalogueItem it) {
    final rec = _face != null && it.faces.contains(_face);
    return CardBox(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.zero,
      onTap: () => _openItem(it),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          PhotoBox(it.photoRef, aspectRatio: 3 / 4),
          if (_favs.contains(it.id)) const Positioned(top: 6, right: 8, child: Text('❤️', style: TextStyle(fontSize: 20))),
          if (rec)
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: C.success, borderRadius: BorderRadius.circular(10)),
                child: const Text('✔ Pour vous', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
              ),
            ),
        ]),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(it.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
            Muted('${categoryEmoji[it.category] ?? ''} ${it.category}', size: 12),
            if (it.salonName.isNotEmpty) Muted('💈 ${it.salonName}', size: 11),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    if (items == null) return const Loading();
    final face = faceShapeById(_face);
    final shown = switch (_cat) {
      'Tout' => items,
      '❤️ Favoris' => items.where((i) => _favs.contains(i.id)).toList(),
      _ => items.where((i) => i.category == _cat).toList(),
    };
    // Avec une forme de visage : on ne garde que les modèles qui lui conviennent,
    // les conseillés en premier.
    final recommended = face == null ? <CatalogueItem>[] : shown.where((i) => i.faces.contains(face.id)).toList();
    final others = face == null ? shown : shown.where((i) => !i.faces.contains(face.id) && i.suits(face.id)).toList();
    final hiddenCount = shown.length - recommended.length - others.length;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Trouvez votre style ✨', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        const Muted('Coiffures, ongles, maquillage… Choisissez un modèle puis proposez-le à votre salon.'),
        const SizedBox(height: 12),
        CardBox(
          color: face == null ? C.primary : C.pink,
          onTap: _pickFace,
          child: Row(children: [
            face == null
                ? const Text('🤳', style: TextStyle(fontSize: 34))
                : FaceShapeIcon(face.id, size: 44, selected: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(face == null ? 'Quelle coiffure pour mon visage ?' : 'Mon visage : ${face.label}',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: face == null ? Colors.white : C.text)),
                Text(face == null ? 'Trouvez votre forme de visage (selfie ou miroir)' : 'Modèles triés pour vous · Modifier',
                    style: TextStyle(fontSize: 13, color: face == null ? Colors.white70 : C.muted)),
              ]),
            ),
            Icon(Icons.chevron_right, color: face == null ? Colors.white : C.primary),
          ]),
        ),
        CardBox(
          color: C.pink,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MakeupTryOnScreen())),
          child: const Row(children: [
            Text('💄', style: TextStyle(fontSize: 30)),
            SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Essayer un maquillage sur ma photo', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                Text('Rouge à lèvres, blush, fard, sourcils', style: TextStyle(fontSize: 13, color: C.muted)),
              ]),
            ),
            Icon(Icons.chevron_right, color: C.primary),
          ]),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Tout', ...catalogueCategories, '❤️ Favoris']
                .map((c) => SelChip(c == 'Tout' || c.startsWith('❤️') ? c : '${categoryEmoji[c]} $c',
                    selected: _cat == c, onTap: () => setState(() => _cat = c)))
                .toList(),
          ),
        ),
        const SizedBox(height: 6),
        if (items.isEmpty) const EmptyState('Le catalogue sera bientôt disponible.'),
        if (items.isNotEmpty && shown.isEmpty)
          EmptyState(_cat == '❤️ Favoris' ? 'Touchez ❤️ sur un modèle pour le garder ici.' : 'Aucun modèle dans cette catégorie pour le moment.'),
        if (recommended.isNotEmpty) ...[
          Label('Conseillés pour un visage ${face!.label.toLowerCase()}'),
          TwoCols(gap: 10, children: recommended.map(_card).toList()),
          if (others.isNotEmpty) const Label('Autres modèles'),
        ],
        if (others.isNotEmpty) TwoCols(gap: 10, children: others.map(_card).toList()),
        if (face != null && hiddenCount > 0)
          Center(
            child: TextButton(
              onPressed: _pickFace,
              child: Text('$hiddenCount modèle(s) moins adapté(s) à votre visage masqué(s)', style: const TextStyle(color: C.muted, fontSize: 12)),
            ),
          ),
        if (face != null) ...[const SizedBox(height: 8), FaceTipsCard(face)],
      ]),
    );
  }
}

/// Fiche d'un modèle du catalogue.
class CatalogueItemScreen extends StatefulWidget {
  final CatalogueItem item;
  final String? face;
  const CatalogueItemScreen({super.key, required this.item, this.face});
  @override
  State<CatalogueItemScreen> createState() => _CatalogueItemScreenState();
}

class _CatalogueItemScreenState extends State<CatalogueItemScreen> {
  bool _fav = false;
  bool _busy = false;
  late CatalogueItem _item = widget.item;

  @override
  void initState() {
    super.initState();
    getFavorites().then((f) { if (mounted) setState(() => _fav = f.contains(widget.item.id)); });
    if (widget.item.sharedDocId != null) {
      withFullPhoto(widget.item).then((x) { if (mounted) setState(() => _item = x); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final it = _item;
    final face = faceShapeById(widget.face);
    final suitsFace = face != null && it.faces.contains(face.id);
    return Scaffold(
      appBar: AppBar(title: Text(it.name), actions: [
        IconButton(
          tooltip: 'Favori',
          icon: Text(_fav ? '❤️' : '🤍', style: const TextStyle(fontSize: 22)),
          onPressed: () async {
            final f = await toggleFavorite(it.id);
            if (mounted) setState(() => _fav = f.contains(it.id));
          },
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        GestureDetector(onTap: () => zoomPhoto(context, it.photoRef), child: PhotoBox(it.photoRef, aspectRatio: 3 / 4, radius: 18)),
        const SizedBox(height: 12),
        Text(it.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        Muted('${categoryEmoji[it.category] ?? ''} ${it.category}${it.duration.isNotEmpty ? '  ·  ⏱ ${it.duration}' : ''}'),
        if (it.salonName.isNotEmpty) Muted('💈 Modèle proposé par ${it.salonName}', size: 12),
        if (suitsFace)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Badge2('✔ Conseillé pour un visage ${face!.label.toLowerCase()}', color: C.success),
          ),
        if (it.description.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 10), child: Text(it.description, style: const TextStyle(height: 1.4))),
        if (it.faces.isNotEmpty) ...[
          const Label('Va bien aux visages'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: it.faces.map((id) => faceShapeById(id)).whereType<FaceShape>().map((f) => Badge2(f.label)).toList(),
          ),
        ],
        const SizedBox(height: 16),
        if (it.category == 'Maquillage')
          Btn('🪞 Essayer un maquillage sur ma photo', kind: BtnKind.accent,
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MakeupTryOnScreen()))),
        Btn('💈 Proposer à mon salon', loading: _busy, onPressed: () async {
          setState(() => _busy = true);
          await proposeToSalon(context, it);
          if (mounted) setState(() => _busy = false);
        }),
        const Center(child: Muted('Le salon confirme le rendez-vous et vous indique son prix.', size: 12)),
      ]),
    );
  }
}

/// Envoie un modèle du catalogue au salon de la cliente.
/// Sans compte : on retient le modèle et on l'envoie vers la connexion.
/// Sans salon : on demande d'abord le code du salon.
Future<void> proposeToSalon(BuildContext context, CatalogueItem item) async {
  final st = context.read<AppState>();
  final nav = Navigator.of(context);
  if (st.user == null) {
    await setPendingItem(item.id);
    if (!context.mounted) return;
    toast(context, 'Connectez-vous ou créez votre compte : votre modèle sera envoyé ensuite.');
    nav.popUntil((r) => r.isFirst);
    guestTab.value = 1;
    return;
  }
  if (st.isManager) {
    toast(context, 'Cette fonction est réservée aux clientes.');
    return;
  }
  try {
    var salonId = st.homeSalonId;
    if (salonId == null) {
      await nav.push(MaterialPageRoute(
        builder: (_) => Scaffold(appBar: AppBar(title: const Text('Code de votre salon')), body: const JoinSalon(popOnSuccess: true)),
      ));
      final u = await db.collection('users').doc(st.user!.uid).get();
      salonId = u.data()?['homeSalonId'] as String?;
      if (salonId == null) return; // la cliente a abandonné
    }
    final salon = await db.collection('salons').doc(salonId).get();
    if (!salon.exists) {
      if (context.mounted) toast(context, 'Votre salon est introuvable. Saisissez à nouveau son code dans « Compte ».');
      return;
    }
    if (!isSubscribed(docMap(salon))) {
      if (context.mounted) toast(context, "Votre salon n'accepte pas de réservations en ligne pour le moment. Contactez-le directement.");
      return;
    }
    final full = await withFullPhoto(item); // photo entière pour le salon
    await nav.push(MaterialPageRoute(builder: (_) => BookScreen(salonId: salonId!, catalogueItem: full)));
  } catch (e) {
    if (context.mounted) toast(context, 'Erreur : $e');
  }
}
