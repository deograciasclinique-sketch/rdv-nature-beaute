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
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), boxShadow: C.shadow),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openItem(it),
          child: AspectRatio(
            aspectRatio: 3 / 4.3,
            child: Stack(fit: StackFit.expand, children: [
              PhotoBox(it.photoRef, expand: true),
              // voile sombre en bas pour lire le nom sur la photo
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.45, 1],
                    colors: [Colors.transparent, Color(0xCC2B0A20)],
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), shape: BoxShape.circle),
                  child: Text(_favs.contains(it.id) ? '❤️' : '🤍', style: const TextStyle(fontSize: 15)),
                ),
              ),
              if (rec)
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(gradient: C.goldGrad, borderRadius: BorderRadius.circular(12)),
                    child: const Text('✨ Pour vous', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                  ),
                ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 11,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(it.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14.5, height: 1.15)),
                  const SizedBox(height: 3),
                  Text(
                    it.salonName.isNotEmpty ? '💈 ${it.salonName}' : '${categoryEmoji[it.category] ?? ''} ${it.category}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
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
      child: ListView(padding: EdgeInsets.zero, children: [
        BrandHeader(
          padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 30),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                clipBehavior: Clip.antiAlias,
                child: Image.asset('assets/icon.png', fit: BoxFit.cover),
              ),
              const SizedBox(width: 10),
              const Text(appName, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
                child: Text('${items.length} modèles', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 22),
            const Text('Trouvez votre\nstyle ✨',
                style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, height: 1.05, letterSpacing: -0.8)),
            const SizedBox(height: 8),
            const Text('Coiffures, ongles, maquillage… Choisissez un modèle puis proposez-le à votre salon.',
                style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.35)),
          ]),
        ),
        Transform.translate(
          offset: const Offset(0, -18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FeatureCard(
              emoji: '🤳',
              leading: face == null ? null : FaceShapeIcon(face.id, size: 40, selected: true),
              title: face == null ? 'Quelle coiffure pour mon visage ?' : 'Mon visage : ${face.label}',
              sub: face == null ? 'Trouvez votre forme de visage (selfie ou miroir)' : 'Modèles triés pour vous · Modifier',
              onTap: _pickFace,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Transform.translate(
          offset: const Offset(0, -12),
          child: FeatureCard(
            emoji: '💄',
            dark: true,
            title: 'Essayer un maquillage sur ma photo',
            sub: 'Rouge à lèvres, blush, fard, sourcils',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MakeupTryOnScreen())),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 10, left: 2),
          child: Text('Explorer', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: C.text)),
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
          TwoCols(gap: 12, children: recommended.map(_card).toList()),
          if (others.isNotEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Label('Autres modèles')),
        ],
        if (others.isNotEmpty) TwoCols(gap: 12, children: others.map(_card).toList()),
        if (face != null && hiddenCount > 0)
          Center(
            child: TextButton(
              onPressed: _pickFace,
              child: Text('$hiddenCount modèle(s) moins adapté(s) à votre visage masqué(s)', style: const TextStyle(color: C.muted, fontSize: 12)),
            ),
          ),
        if (face != null) ...[const SizedBox(height: 8), FaceTipsCard(face)],
          ]),
        ),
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
