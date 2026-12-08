import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        label: const Text('+ Nouveau modèle', style: TextStyle(fontWeight: FontWeight.w800)),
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
  bool _saving = false;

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
      'updatedAt': FieldValue.serverTimestamp(),
    };
    try {
      if (widget.model != null) {
        await col.doc(widget.model!['id']).update(data);
      } else {
        await col.add({...data, 'createdAt': FieldValue.serverTimestamp()});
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
        const SizedBox(height: 8),
        Field(label: 'Description (facultatif)', hint: 'Mèches comprises ? Longueur ?…', controller: _desc, multiline: true),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: C.primary,
          title: const Text('Visible par les clientes', style: TextStyle(fontWeight: FontWeight.w700)),
          value: _active,
          onChanged: (v) => setState(() => _active = v),
        ),
        Btn('Enregistrer', onPressed: _save, loading: _saving),
        if (widget.model != null) Btn('🗑 Supprimer', kind: BtnKind.outline, onPressed: _delete),
      ]),
    );
  }
}
