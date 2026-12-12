import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../catalogue/catalogue_data.dart';
import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

class BookScreen extends StatefulWidget {
  final String salonId;
  final String? modelId;
  final bool custom;

  /// Modèle choisi dans le catalogue général (photo rangée dans l'APK).
  final CatalogueItem? catalogueItem;
  const BookScreen({super.key, required this.salonId, this.modelId, this.custom = false, this.catalogueItem});
  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> {
  J? _salon;
  J? _model;
  String? _date;
  String? _time;
  // Créneaux occupés : heure et coiffeuse (vide = sans préférence).
  List<(String, String)> _busy = [];
  String _stylist = ''; // '' = peu importe
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _photo;
  final _note = TextEditingController();
  bool _saving = false;
  StreamSubscription? _busySub;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppState>().profile;
    _name.text = '${p?['name'] ?? ''}';
    _phone.text = '${p?['phone'] ?? ''}';
    _load();
  }

  /// Coiffeuses du salon (réglages du salon).
  List<String> get _stylists =>
      ((_salon?['stylists'] as List?) ?? []).map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList();

  Future<void> _load() async {
    final s = await db.collection('salons').doc(widget.salonId).get();
    J? m;
    if (widget.modelId != null) {
      m = docMap(await db.collection('salons').doc(widget.salonId).collection('models').doc(widget.modelId).get());
    }
    if (mounted) setState(() { _salon = docMap(s); _model = m; });
  }

  @override
  void dispose() {
    _busySub?.cancel();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _pickDate(String d) {
    setState(() { _date = d; _time = null; _busy = []; });
    _busySub?.cancel();
    _busySub = db.collection('salons').doc(widget.salonId).collection('busy').where('date', isEqualTo: d).snapshots().listen(
          (s) => setState(() => _busy = s.docs.map((x) => ('${x.data()['time']}', '${x.data()['stylist'] ?? ''}')).toList()),
        );
  }

  List<DateTime> _days() {
    final closed = ((_salon?['closedDays'] as List?) ?? []).map((e) => (e as num).toInt()).toSet();
    final now = DateTime.now();
    final out = <DateTime>[];
    for (var i = 0; out.length < 14 && i < 30; i++) {
      final d = DateTime(now.year, now.month, now.day + i);
      if (!closed.contains(jsDay(d))) out.add(d);
    }
    return out;
  }

  List<(String, bool)> _slots() {
    final s = _salon;
    if (s == null || _date == null) return [];
    final chairs = numOf(s['chairs'] ?? 1).toInt().clamp(1, 50);
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    final out = <(String, bool)>[];
    for (var m = toMinutes('${s['openTime'] ?? '08:00'}'); m <= toMinutes('${s['closeTime'] ?? '20:00'}') - 30; m += 30) {
      final t = fromMinutes(m);
      final taken = _busy.where((b) => b.$1 == t).length;
      final stylistBusy = _stylist.isNotEmpty && _busy.any((b) => b.$1 == t && b.$2 == _stylist);
      final past = _date == today() && m <= nowMin + 30;
      out.add((t, taken >= chairs || stylistBusy || past));
    }
    return out;
  }

  Future<void> _confirm() async {
    if (widget.custom && _photo == null) { toast(context, 'Ajoutez la photo du modèle que vous voulez.'); return; }
    if (_date == null || _time == null) { toast(context, 'Choisissez un jour et une heure.'); return; }
    final name = _name.text.trim();
    final phone = digits(_phone.text);
    if (name.isEmpty || phone.length < 8) { toast(context, 'Entrez votre nom et votre numéro WhatsApp.'); return; }
    final st = context.read<AppState>();
    final s = _salon!;
    final cat = widget.catalogueItem;
    setState(() => _saving = true);
    try {
      // Nom et numéro gardés pour les prochaines réservations.
      if (name != '${st.profile?['name'] ?? ''}' || phone != '${st.profile?['phone'] ?? ''}') {
        await db.collection('users').doc(st.user!.uid).update({'name': name, 'phone': phone});
      }
      final batch = db.batch();
      final ap = db.collection('appointments').doc();
      batch.set(ap, {
        'salonId': widget.salonId,
        'salonName': s['name'],
        'salonOwnerId': s['ownerId'],
        'clientId': st.user!.uid,
        'clientName': name,
        'clientPhone': phone,
        'stylist': _stylist,
        'type': widget.custom ? 'custom' : cat != null ? 'catalogue_general' : 'catalogue',
        'modelId': _model?['id'] ?? cat?.id,
        'modelName': cat != null ? '📖 ${cat.name} (${cat.category})' : _model?['name'] ?? 'Modèle personnel',
        'modelPhoto': widget.custom ? _photo : cat?.photoRef ?? _model?['photo'],
        'price': _model?['price'],
        'note': _note.text.trim(),
        'date': _date,
        'time': _time,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(db.collection('salons').doc(widget.salonId).collection('busy').doc(ap.id),
          {'date': _date, 'time': _time, 'clientId': st.user!.uid, 'stylist': _stylist});
      await batch.commit();
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Demande envoyée ✅'),
          content: Text('Votre rendez-vous du ${prettyDate(_date!)} à $_time attend la confirmation du salon.\n'
              'Vous serez prévenue dans « Mes RDV ».'),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) toast(context, 'Erreur : $e');
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = _salon;
    if (s == null || (widget.modelId != null && _model == null)) return const Loading();
    final m = _model;
    final slots = _slots();

    return Scaffold(
      appBar: AppBar(title: Text(widget.custom ? 'Envoyer mon modèle' : 'Réserver')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Muted('chez ${s['name']}'),
        const SizedBox(height: 12),
        if (widget.custom)
          CardBox(
            onTap: () async {
              final p = await askPhoto(context);
              if (p != null) setState(() => _photo = p);
            },
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Label('Photo du modèle souhaité'),
              PhotoBox(_photo, aspectRatio: 3 / 4, radius: 12),
              const SizedBox(height: 8),
              Text(_photo != null ? 'Changer la photo' : '📷 Choisir depuis mon téléphone',
                  textAlign: TextAlign.center, style: const TextStyle(color: C.primary, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Muted('Le salon vous indiquera le prix en confirmant le rendez-vous.', size: 12),
            ]),
          )
        else if (widget.catalogueItem != null)
          CardBox(
            child: Row(children: [
              PhotoBox(widget.catalogueItem!.photoRef, width: 70, height: 90, radius: 10),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.catalogueItem!.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const Muted('Modèle du catalogue. Le salon vous indiquera le prix en confirmant.', size: 12),
                ]),
              ),
            ]),
          )
        else if (m != null)
          CardBox(
            child: Row(children: [
              PhotoBox(m['photo'] as String?, width: 70, height: 90, radius: 10),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${m['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  Text(money(m['price']), style: const TextStyle(color: C.primary, fontWeight: FontWeight.w800, fontSize: 16)),
                  if ('${m['duration'] ?? ''}'.isNotEmpty) Muted('⏱ ${m['duration']}'),
                ]),
              ),
            ]),
          ),
        const Label('Choisissez le jour'),
        SizedBox(
          height: 82,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: _days().map((d) {
              final key = ymd(d);
              final on = _date == key;
              return GestureDetector(
                onTap: () => _pickDate(key),
                child: Container(
                  width: 62,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: on ? C.primary : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: on ? C.primary : C.border),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(joursCourts[jsDay(d)], style: TextStyle(color: on ? Colors.white : C.muted, fontSize: 12)),
                    Text('${d.day}', style: TextStyle(color: on ? Colors.white : C.text, fontWeight: FontWeight.w900, fontSize: 20)),
                    Text(moisCourts[d.month - 1], style: TextStyle(color: on ? Colors.white : C.muted, fontSize: 11)),
                  ]),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (_stylists.isNotEmpty) ...[
          const Label('Avec quelle coiffeuse ?'),
          Wrap(children: [
            SelChip('Peu importe', selected: _stylist.isEmpty, onTap: () => setState(() { _stylist = ''; _time = null; })),
            for (final n in _stylists)
              SelChip(n, selected: _stylist == n, onTap: () => setState(() { _stylist = n; _time = null; })),
          ]),
          const SizedBox(height: 12),
        ],
        if (_date != null) ...[
          const Label("Choisissez l'heure"),
          Wrap(
            children: slots
                .map((x) => SelChip(x.$1, selected: _time == x.$1, disabled: x.$2, onTap: () => setState(() => _time = x.$1)))
                .toList(),
          ),
          if (slots.isNotEmpty && slots.every((x) => x.$2))
            const Text('Plus de place ce jour-là, choisissez un autre jour.', style: TextStyle(color: C.danger)),
        ],
        const SizedBox(height: 12),
        Field(label: 'Votre nom', hint: 'Nom et prénom', controller: _name),
        Field(label: 'Votre numéro WhatsApp', hint: 'ex : 70 00 00 00', controller: _phone, keyboard: TextInputType.phone),
        const Muted('Le salon vous confirme le rendez-vous sur WhatsApp.', size: 12),
        const SizedBox(height: 8),
        Field(label: 'Message au salon (facultatif)', hint: 'ex : cheveux longs, je veux une couleur rouge…', controller: _note, multiline: true),
        Btn(widget.custom ? 'Envoyer ma commande' : 'Confirmer la réservation', onPressed: _confirm, loading: _saving),
        const Center(child: Muted('Paiement au salon.', size: 12)),
      ]),
    );
  }
}
