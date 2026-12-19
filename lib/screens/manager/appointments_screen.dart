import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});
  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  List<J> _list = [];
  String _filter = 'todo';
  String _who = '*'; // '*' = toutes les coiffeuses, '' = sans préférence
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AppState>().user!.uid;
    _sub = db.collection('appointments').where('salonOwnerId', isEqualTo: uid).snapshots().listen(
          (s) => setState(() => _list = s.docs.map(docMap).toList()),
        );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  J get _salon => context.read<AppState>().salon!;

  List<String> get _stylists =>
      ((context.read<AppState>().salon?['stylists'] as List?) ?? []).map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList();

  /// Message de confirmation prêt à envoyer à la cliente sur WhatsApp.
  String _confirmText(J a, int price, String stylist, String msg) =>
      'Bonjour ${a['clientName']}, votre rendez-vous chez ${_salon['name']} est confirmé ✅\n'
      '📅 ${prettyDate(a['date'])} à ${a['time']}\n'
      '💇🏾‍♀️ ${a['type'] == 'custom' ? 'Votre modèle' : a['modelName']}${stylist.isNotEmpty ? ' avec $stylist' : ''}\n'
      '💰 ${money(price)}'
      '${msg.isNotEmpty ? '\n📝 $msg' : ''}\n'
      '📍 ${_salon['name']}${'${_salon['address'] ?? ''}'.isNotEmpty ? ', ${_salon['address']}' : ''}\n\n'
      'Merci de venir à l\'heure 🙏 Pour changer ou annuler, répondez à ce message.\n'
      'À bientôt ! 💖';

  Future<void> _refuse(J a) async {
    final ok = await confirmDialog(context, 'Refuser / annuler ce rendez-vous ?', '${a['clientName']} – ${prettyDate(a['date'])} ${a['time']}',
        ok: 'Oui', danger: true);
    if (!ok) return;
    final b = db.batch();
    b.update(db.collection('appointments').doc(a['id']), {'status': 'refused'});
    b.delete(db.collection('salons').doc(_salon['id']).collection('busy').doc(a['id']));
    await b.commit();
  }

  /// mode : 'confirm' (fixer le prix) ou 'done' (encaisser au prix réellement payé)
  Future<void> _open(String mode, J a) async {
    final price = TextEditingController(text: a['price'] != null ? '${numOf(a['price']).round()}' : '');
    final msg = TextEditingController();
    var pay = 'Espèces';
    var stylist = '${a['stylist'] ?? ''}';
    var sendWa = true;
    var saving = false;
    final stylists = _stylists;
    final salonId = _salon['id'];

    await bottomForm(context, (c, setS) {
      Future<void> submit() async {
        final p = digitsInt(price.text);
        if (p <= 0) {
          toast(c, 'Entrez le prix.');
          return;
        }
        setS(() => saving = true);
        try {
          final b = db.batch();
          if (mode == 'confirm') {
            b.update(db.collection('appointments').doc(a['id']),
                {'status': 'confirmed', 'price': p, 'salonMessage': msg.text.trim(), 'stylist': stylist});
            b.set(db.collection('salons').doc(salonId).collection('busy').doc(a['id']),
                {'date': a['date'], 'time': a['time'], 'clientId': a['clientId'], 'stylist': stylist});
          } else {
            b.update(db.collection('appointments').doc(a['id']), {'status': 'done', 'paidPrice': p});
            b.delete(db.collection('salons').doc(salonId).collection('busy').doc(a['id']));
            b.set(db.collection('salons').doc(salonId).collection('sales').doc(), {
              'type': 'service',
              'refId': a['modelId'],
              'label': a['modelName'],
              'qty': 1,
              'listPrice': a['price'] ?? p,
              'soldPrice': p,
              'cost': 0,
              'payMode': pay,
              'clientName': a['clientName'],
              'appointmentId': a['id'],
              'date': today(),
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
          await b.commit();
          if (mode == 'confirm' && sendWa && '${a['clientPhone'] ?? ''}'.isNotEmpty) {
            openWhatsApp(a['clientPhone'], _confirmText(a, p, stylist, msg.text.trim()));
          }
          if (c.mounted) Navigator.pop(c);
        } catch (e) {
          setS(() => saving = false);
          if (c.mounted) toast(c, 'Erreur : $e');
        }
      }

      return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        TitleText(mode == 'confirm' ? 'Confirmer le rendez-vous' : 'Encaisser la prestation'),
        Muted('${a['clientName']} · ${a['modelName']}'),
        const SizedBox(height: 12),
        Field(
          label: mode == 'confirm' ? 'Prix annoncé à la cliente (F)' : 'Prix réellement payé (F)',
          controller: price,
          keyboard: TextInputType.number,
        ),
        if (mode == 'confirm') ...[
          if (stylists.isNotEmpty) ...[
            const Label('Coiffeuse'),
            Wrap(children: [
              SelChip('Au choix', selected: stylist.isEmpty, onTap: () => setS(() => stylist = '')),
              for (final n in stylists) SelChip(n, selected: stylist == n, onTap: () => setS(() => stylist = n)),
            ]),
          ],
          Field(label: 'Message à la cliente (facultatif)', hint: 'ex : Venez avec les mèches', controller: msg),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: sendWa,
            onChanged: (v) => setS(() => sendWa = v ?? true),
            title: const Text('Envoyer la confirmation à la cliente sur WhatsApp'),
          ),
        ] else ...[
          const Label('Mode de paiement'),
          Wrap(children: payModes.map((m) => SelChip(m, selected: pay == m, onTap: () => setS(() => pay = m))).toList()),
        ],
        Btn('Valider', onPressed: submit, loading: saving),
        Btn('Fermer', kind: BtnKind.outline, onPressed: () => Navigator.pop(c)),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = today();
    bool active(J a) => a['status'] == 'pending' || a['status'] == 'confirmed';
    List<J> shown;
    switch (_filter) {
      case 'todo':
        shown = _list.where((a) => a['status'] == 'pending').toList();
      case 'today':
        shown = _list.where((a) => a['date'] == t && active(a)).toList();
      case 'next':
        shown = _list.where((a) => '${a['date']}'.compareTo(t) >= 0 && a['status'] == 'confirmed').toList();
      default:
        shown = _list.where((a) => !active(a) || '${a['date']}'.compareTo(t) < 0).toList();
    }
    if (_who != '*') shown = shown.where((a) => '${a['stylist'] ?? ''}' == _who).toList();
    final stylists = ((context.watch<AppState>().salon?['stylists'] as List?) ?? [])
        .map((e) => '$e'.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final asc = _filter != 'history';
    shown.sort((a, b) => (asc ? 1 : -1) * '${a['date']}${a['time']}'.compareTo('${b['date']}${b['time']}'));
    final nTodo = _list.where((a) => a['status'] == 'pending').length;
    final nToday = _list.where((a) => a['date'] == t && active(a)).length;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: Wrap(children: [
          SelChip('À confirmer${nTodo > 0 ? ' ($nTodo)' : ''}', selected: _filter == 'todo', onTap: () => setState(() => _filter = 'todo')),
          SelChip("Aujourd'hui${nToday > 0 ? ' ($nToday)' : ''}", selected: _filter == 'today', onTap: () => setState(() => _filter = 'today')),
          SelChip('À venir', selected: _filter == 'next', onTap: () => setState(() => _filter = 'next')),
          SelChip('Historique', selected: _filter == 'history', onTap: () => setState(() => _filter = 'history')),
        ]),
      ),
      if (stylists.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          child: Wrap(children: [
            SelChip('Toutes', selected: _who == '*', onTap: () => setState(() => _who = '*')),
            for (final n in stylists) SelChip('💇🏾‍♀️ $n', selected: _who == n, onTap: () => setState(() => _who = n)),
            SelChip('Sans coiffeuse', selected: _who == '', onTap: () => setState(() => _who = '')),
          ]),
        ),
      Expanded(
        child: shown.isEmpty
            ? const EmptyState('Aucun rendez-vous ici.')
            : ListView(
                padding: const EdgeInsets.all(12),
                children: shown.map((a) {
                  final st = statusOf(a['status']);
                  return CardBox(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        GestureDetector(
                          onTap: () => zoomPhoto(context, a['modelPhoto']),
                          child: PhotoBox(a['modelPhoto'] as String?, width: 80, height: 104, radius: 10),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(child: Text('${a['clientName']}', style: const TextStyle(fontWeight: FontWeight.w800))),
                              Badge2(st.label, color: st.color),
                            ]),
                            Text(a['type'] == 'custom' ? '📸 Modèle envoyé par la cliente' : '${a['modelName']}'),
                            Muted('📅 ${prettyDate(a['date'])} à ${a['time']}'),
                            if ('${a['stylist'] ?? ''}'.isNotEmpty) Muted('💇🏾‍♀️ avec ${a['stylist']}'),
                            Text(a['price'] != null ? money(a['price']) : 'Prix à fixer',
                                style: const TextStyle(color: C.primary, fontWeight: FontWeight.w700)),
                            if ('${a['note'] ?? ''}'.isNotEmpty) Text('« ${a['note']} »', style: const TextStyle(fontStyle: FontStyle.italic)),
                          ]),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        Btn('📞', small: true, kind: BtnKind.outline, onPressed: () => callPhone(a['clientPhone'])),
                        Btn('WhatsApp', small: true, kind: BtnKind.success, onPressed: () => openWhatsApp(a['clientPhone'])),
                        if (a['status'] == 'pending') Btn('✔ Confirmer', small: true, onPressed: () => _open('confirm', a)),
                        if (a['status'] == 'pending') Btn('Refuser', small: true, kind: BtnKind.danger, onPressed: () => _refuse(a)),
                        if (a['status'] == 'confirmed') Btn('✔ Terminé + encaisser', small: true, kind: BtnKind.success, onPressed: () => _open('done', a)),
                        if (a['status'] == 'confirmed') Btn('Annuler', small: true, kind: BtnKind.danger, onPressed: () => _refuse(a)),
                      ]),
                    ]),
                  );
                }).toList(),
              ),
      ),
    ]);
  }
}
