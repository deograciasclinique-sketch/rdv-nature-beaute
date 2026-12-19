import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../catalogue/face_shapes.dart';
import '../../catalogue/families.dart';
import '../../catalogue/shared_catalogue.dart';
import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

// ============================ LISTE DES MODÈLES ============================
class ModelsScreen extends StatefulWidget {
  const ModelsScreen({super.key});
  @override
  State<ModelsScreen> createState() => _ModelsScreenState();
}

class _ModelsScreenState extends State<ModelsScreen> {
  late final Stream<QuerySnapshot<J>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = db.collection('salons').doc(context.read<AppState>().salon!['id']).collection('models').snapshots();
  }

  void _openForm([J? m]) => Navigator.push(context, MaterialPageRoute(builder: (_) => ModelForm(model: m)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'bulk',
            backgroundColor: const Color(0xFFE08A2E),
            foregroundColor: Colors.white,
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BulkPhotosScreen())),
            icon: const Icon(Icons.photo_library_rounded),
            label: const Text('Plusieurs photos', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: 'new',
            backgroundColor: C.primary,
            foregroundColor: Colors.white,
            onPressed: () => _openForm(),
            label: const Text('+ Nouveau modèle', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<J>>(
        stream: _stream,
        builder: (c, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final models = snap.data!.docs.map(docMap).toList()
            ..sort((a, b) {
              final x = '${a['category'] ?? ''}'.compareTo('${b['category'] ?? ''}');
              return x != 0 ? x : '${a['name']}'.compareTo('${b['name']}');
            });
          return ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 90), children: [
            const Muted('Vos modèles de coiffure avec leurs prix. Les clientes les voient et réservent directement.'),
            const SizedBox(height: 10),
            if (models.isEmpty) const EmptyState('Aucun modèle.\nAjoutez vos coiffures avec photo et prix.'),
            TwoCols(
              gap: 10,
              children: models
                  .map((m) => CardBox(
                        margin: EdgeInsets.zero,
                        padding: EdgeInsets.zero,
                        onTap: () => _openForm(m),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          PhotoBox(m['photo'] as String?, aspectRatio: 3 / 4),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${m['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(money(m['price']), style: const TextStyle(color: C.primary, fontWeight: FontWeight.w800)),
                              Muted('${m['category'] ?? ''}', size: 11),
                              if (m['active'] == false) const Badge2('Masqué', color: C.muted),
                              if (m['shared'] == true) const Badge2('📖 Catalogue général', color: C.info),
                            ]),
                          ),
                        ]),
                      ))
                  .toList(),
            ),
          ]);
        },
      ),
    );
  }
}

// ============================ FORMULAIRE MODÈLE ============================
class ModelForm extends StatefulWidget {
  final J? model;
  const ModelForm({super.key, this.model});
  @override
  State<ModelForm> createState() => _ModelFormState();
}

class _ModelFormState extends State<ModelForm> {
  late String? _photo = widget.model?['photo'];
  late final _name = TextEditingController(text: widget.model?['name'] ?? '');
  late final _price = TextEditingController(text: widget.model?['price'] != null ? '${numOf(widget.model!['price']).round()}' : '');
  late final _duration = TextEditingController(text: widget.model?['duration'] ?? '');
  late final _desc = TextEditingController(text: widget.model?['description'] ?? '');
  late String _category = widget.model?['category'] ?? 'Tresses';
  late bool _active = widget.model?['active'] != false;
  late final List<String> _faces = ((widget.model?['faces'] as List?) ?? const []).map((e) => '$e').toList();
  late bool _shared = widget.model?['shared'] == true;
  late String _famille = widget.model?['famille'] ?? '';
  bool _saving = false;

  bool get _isHair => catalogueCategoryOf(_category) == 'Coiffures';

  CollectionReference<J> get _col => db.collection('salons').doc(context.read<AppState>().salon!['id']).collection('models');

  Future<void> _save() async {
    final p = digitsInt(_price.text);
    if (_name.text.trim().isEmpty || p <= 0) {
      toast(context, 'Le nom et le prix sont obligatoires.');
      return;
    }
    if (_photo == null) {
      toast(context, 'Ajoutez une photo du modèle.');
      return;
    }
    setState(() => _saving = true);
    final col = _col;
    final data = {
      'photo': _photo,
      'name': _name.text.trim(),
      'price': p,
      'duration': _duration.text.trim(),
      'category': _category,
      'description': _desc.text.trim(),
      'active': _active,
      'faces': _isHair ? _faces : <String>[],
      'famille': famillesOf(catalogueCategoryOf(_category)).any((f) => f.id == _famille) ? _famille : '',
      'shared': _shared,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final salon = context.read<AppState>().salon!;
    try {
      String modelId;
      if (widget.model != null) {
        modelId = widget.model!['id'];
        await col.doc(modelId).update(data);
      } else {
        modelId = (await col.add({...data, 'createdAt': FieldValue.serverTimestamp()})).id;
      }
      // Catalogue général : on (re)propose le modèle, ou on le retire.
      try {
        if (_shared && _active) {
          await shareModel(salon: salon, modelId: modelId, model: data);
          if (mounted) toast(context, 'Modèle envoyé pour validation au catalogue général 📖');
        } else if (widget.model?['shared'] == true) {
          await unshareModel('${salon['id']}', modelId);
        }
      } catch (e) {
        if (mounted) toast(context, 'Modèle enregistré, mais pas envoyé au catalogue : $e');
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        toast(context, 'Erreur : $e');
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _delete() async {
    final col = _col;
    if (!await confirmDialog(context, 'Supprimer ce modèle ?', _name.text, ok: 'Supprimer', danger: true)) return;
    await col.doc(widget.model!['id']).delete();
    if (widget.model!['shared'] == true && mounted) {
      try {
        await unshareModel('${context.read<AppState>().salon!['id']}', widget.model!['id']);
      } catch (_) {}
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.model != null ? 'Modifier le modèle' : 'Nouveau modèle')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        GestureDetector(
          onTap: () async {
            final p = await askPhoto(context);
            if (p != null) setState(() => _photo = p);
          },
          child: Column(children: [
            PhotoBox(_photo, width: 210, height: 280, radius: 16),
            const SizedBox(height: 8),
            Text(_photo != null ? '🔄 Changer la photo' : '📷 Ajouter la photo (galerie ou appareil)',
                style: const TextStyle(color: C.primary, fontWeight: FontWeight.w800)),
          ]),
        ),
        const SizedBox(height: 14),
        Field(label: 'Nom du modèle', hint: 'ex : Knotless braids mi-dos', controller: _name),
        Row(children: [
          Expanded(child: Field(label: 'Prix (F CFA)', hint: 'ex : 7500', controller: _price, keyboard: TextInputType.number)),
          const SizedBox(width: 10),
          Expanded(child: Field(label: 'Durée', hint: 'ex : 3 h', controller: _duration)),
        ]),
        const Label('Catégorie'),
        Wrap(children: categories.map((c) => SelChip(c, selected: _category == c, onTap: () => setState(() => _category = c))).toList()),
        if (famillesOf(catalogueCategoryOf(_category)).isNotEmpty) ...[
          const Label('Famille du modèle (les clientes voient tous les modèles d\'une famille ensemble)'),
          Wrap(
            children: famillesOf(catalogueCategoryOf(_category))
                .map((f) => SelChip('${f.emoji} ${f.label}',
                    selected: _famille == f.id, onTap: () => setState(() => _famille = _famille == f.id ? '' : f.id)))
                .toList(),
          ),
        ],
        const SizedBox(height: 8),
        Field(label: 'Description (facultatif)', hint: 'Mèches comprises ? Longueur ?…', controller: _desc, multiline: true),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: C.primary,
          title: const Text('Visible par les clientes', style: TextStyle(fontWeight: FontWeight.w700)),
          value: _active,
          onChanged: (v) => setState(() => _active = v),
        ),
        if (_isHair) ...[
          const Label('Va bien aux visages (pour le tri du catalogue)'),
          Wrap(
            children: faceShapes
                .map((f) => SelChip(f.label,
                    selected: _faces.contains(f.id),
                    onTap: () => setState(() {
                          if (!_faces.remove(f.id)) _faces.add(f.id);
                        })))
                .toList(),
          ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: C.primary,
          title: const Text('📖 Proposer au catalogue général', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text("Toutes les clientes de l'application verront ce modèle avec le nom de votre salon, "
              'après validation. Gratuit.'),
          value: _shared,
          onChanged: (v) => setState(() => _shared = v),
        ),
        if (widget.model != null && widget.model!['shared'] == true) _SharedStatus(modelId: widget.model!['id']),
        Btn('Enregistrer', onPressed: _save, loading: _saving),
        if (widget.model != null) Btn('🗑 Supprimer', kind: BtnKind.outline, onPressed: _delete),
      ]),
    );
  }
}

/// État du modèle dans le catalogue général (en attente, validé, refusé).
class _SharedStatus extends StatelessWidget {
  final String modelId;
  const _SharedStatus({required this.modelId});
  @override
  Widget build(BuildContext context) {
    final salonId = '${context.read<AppState>().salon!['id']}';
    return StreamBuilder<DocumentSnapshot<J>>(
      stream: sharedCol.doc(sharedId(salonId, modelId)).snapshots(),
      builder: (c, snap) {
        if (snap.hasError || !(snap.data?.exists ?? false)) return const SizedBox();
        final d = snap.data!.data()!;
        final (label, color) = switch (d['status']) {
          'approved' => ('✅ Visible dans le catalogue général', C.success),
          'rejected' => ('❌ Refusé${'${d['rejectReason'] ?? ''}'.isNotEmpty ? ' : ${d['rejectReason']}' : ''}', C.danger),
          _ => ('⏳ En attente de validation', C.warning),
        };
        return Padding(padding: const EdgeInsets.only(bottom: 8), child: Badge2(label, color: color));
      },
    );
  }
}


// ============================ AJOUT GROUPÉ DE PHOTOS ============================
/// Le salon choisit une famille (Nappy, Tresses…), une catégorie et un prix,
/// puis sélectionne PLUSIEURS photos d'un coup : un modèle est créé par photo.
class BulkPhotosScreen extends StatefulWidget {
  const BulkPhotosScreen({super.key});
  @override
  State<BulkPhotosScreen> createState() => _BulkPhotosScreenState();
}

class _BulkPhotosScreenState extends State<BulkPhotosScreen> {
  final List<String> _photos = [];
  String _category = 'Tresses';
  String _famille = '';
  final _price = TextEditingController();
  final _duration = TextEditingController();
  final _baseName = TextEditingController();
  bool _shared = false;
  bool _active = true;
  bool _saving = false;
  int _done = 0;

  bool get _isHair => catalogueCategoryOf(_category) == 'Coiffures';

  CollectionReference<J> get _col =>
      db.collection('salons').doc(context.read<AppState>().salon!['id']).collection('models');

  @override
  void initState() {
    super.initState();
    // Si une famille est choisie, son nom sert de nom de base par défaut.
    _baseName.text = '';
  }

  Future<void> _addPhotos() async {
    try {
      final got = await pickPhotos();
      if (got.isNotEmpty) setState(() => _photos.addAll(got));
    } catch (e) {
      if (mounted) toast(context, 'Erreur photo : $e');
    }
  }

  String _nameFor(int i) {
    final base = _baseName.text.trim().isNotEmpty
        ? _baseName.text.trim()
        : (familleById(_famille)?.label ?? _category);
    return _photos.length == 1 ? base : '$base ${i + 1}';
  }

  Future<void> _save() async {
    if (_photos.isEmpty) {
      toast(context, 'Choisissez au moins une photo.');
      return;
    }
    final p = digitsInt(_price.text);
    setState(() { _saving = true; _done = 0; });
    final salon = context.read<AppState>().salon!;
    final fam = famillesOf(catalogueCategoryOf(_category)).any((f) => f.id == _famille) ? _famille : '';
    try {
      // Par lots de 400 (limite d'un batch Firestore), mais une photo reste un document.
      for (var start = 0; start < _photos.length; start += 400) {
        final batch = db.batch();
        final end = (start + 400).clamp(0, _photos.length);
        final created = <String, J>{};
        for (var i = start; i < end; i++) {
          final ref = _col.doc();
          final data = {
            'photo': _photos[i],
            'name': _nameFor(i),
            'price': p,
            'duration': _duration.text.trim(),
            'category': _category,
            'description': '',
            'active': _active,
            'faces': <String>[],
            'famille': fam,
            'shared': _shared,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          };
          batch.set(ref, data);
          created[ref.id] = data;
        }
        await batch.commit();
        // Proposer au catalogue général, si demandé.
        if (_shared && _active) {
          for (final e in created.entries) {
            try {
              await shareModel(salon: salon, modelId: e.key, model: e.value);
            } catch (_) {}
          }
        }
        if (mounted) setState(() => _done = end);
      }
      if (mounted) {
        toast(context, '${_photos.length} modèle${_photos.length > 1 ? 's' : ''} ajouté${_photos.length > 1 ? 's' : ''} ✅');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        toast(context, 'Erreur : $e');
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fams = famillesOf(catalogueCategoryOf(_category));
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter plusieurs photos')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Muted('Choisissez la famille et le prix, puis sélectionnez plusieurs photos d\'un coup. '
            'Chaque photo devient un modèle. Vous pourrez renommer ou changer le prix de chacun ensuite.'),
        const SizedBox(height: 14),
        const Label('Catégorie'),
        Wrap(children: categories.map((c) => SelChip(c, selected: _category == c, onTap: () => setState(() { _category = c; _famille = ''; }))).toList()),
        if (fams.isNotEmpty) ...[
          const Label('Famille (toutes ces photos iront dans la même famille)'),
          Wrap(children: fams.map((f) => SelChip('${f.emoji} ${f.label}', selected: _famille == f.id, onTap: () => setState(() => _famille = _famille == f.id ? '' : f.id))).toList()),
        ],
        Row(children: [
          Expanded(child: Field(label: 'Prix commun (F CFA)', hint: 'ex : 7500', controller: _price, keyboard: TextInputType.number)),
          const SizedBox(width: 10),
          Expanded(child: Field(label: 'Durée (facultatif)', hint: 'ex : 3 h', controller: _duration)),
        ]),
        Field(label: 'Nom de base (facultatif)', hint: familleById(_famille)?.label ?? 'ex : Knotless', controller: _baseName),
        const Muted('Les modèles seront nommés « Nom 1 », « Nom 2 »… Vous pourrez les renommer un par un.', size: 11.5),
        const SizedBox(height: 12),
        Btn('📷 Choisir des photos (plusieurs à la fois)', kind: BtnKind.outline, onPressed: _saving ? null : _addPhotos),
        if (_photos.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('${_photos.length} photo${_photos.length > 1 ? 's' : ''} choisie${_photos.length > 1 ? 's' : ''}',
                style: const TextStyle(fontWeight: FontWeight.w800, color: C.text)),
            if (!_saving)
              TextButton(onPressed: () => setState(_photos.clear), child: const Text('Tout enlever')),
          ]),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.78),
            itemCount: _photos.length,
            itemBuilder: (_, i) => Stack(fit: StackFit.expand, children: [
              ClipRRect(borderRadius: BorderRadius.circular(12), child: PhotoBox(_photos[i], expand: true)),
              if (!_saving)
                Positioned(
                  top: 2, right: 2,
                  child: GestureDetector(
                    onTap: () => setState(() => _photos.removeAt(i)),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                      child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                    ),
                  ),
                ),
            ]),
          ),
        ],
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: C.primary,
          title: const Text('Visible par les clientes', style: TextStyle(fontWeight: FontWeight.w700)),
          value: _active,
          onChanged: _saving ? null : (v) => setState(() => _active = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: C.primary,
          title: const Text('📖 Proposer toutes ces photos au catalogue général', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('Après validation. Gratuit.'),
          value: _shared,
          onChanged: _saving ? null : (v) => setState(() => _shared = v),
        ),
        const SizedBox(height: 6),
        if (_saving)
          Column(children: [
            LinearProgressIndicator(value: _photos.isEmpty ? null : _done / _photos.length, color: C.primary, backgroundColor: C.pink),
            const SizedBox(height: 6),
            Muted('Envoi… $_done / ${_photos.length}'),
          ])
        else
          Btn('Ajouter ${_photos.isEmpty ? '' : '${_photos.length} '}modèle${_photos.length > 1 ? 's' : ''}', onPressed: _save),
      ]),
    );
  }
}
