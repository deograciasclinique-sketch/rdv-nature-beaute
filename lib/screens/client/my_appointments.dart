import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

class MyAppointments extends StatefulWidget {
  const MyAppointments({super.key});
  @override
  State<MyAppointments> createState() => _MyAppointmentsState();
}

class _MyAppointmentsState extends State<MyAppointments> {
  late final Stream<QuerySnapshot<J>> _stream;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AppState>().user!.uid;
    _stream = db.collection('appointments').where('clientId', isEqualTo: uid).snapshots();
  }

  Future<void> _cancel(J a) async {
    final ok = await confirmDialog(context, 'Annuler ce rendez-vous ?', '${a['modelName']} – ${prettyDate(a['date'])} à ${a['time']}',
        ok: 'Oui, annuler', danger: true);
    if (!ok) return;
    final b = db.batch();
    b.update(db.collection('appointments').doc(a['id']), {'status': 'cancelled'});
    b.delete(db.collection('salons').doc(a['salonId']).collection('busy').doc(a['id']));
    await b.commit();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<J>>(
      stream: _stream,
      builder: (c, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final list = snap.data!.docs.map(docMap).toList()
          ..sort((a, b) => '${b['date']}${b['time']}'.compareTo('${a['date']}${a['time']}'));
        if (list.isEmpty) return const EmptyState("Vous n'avez pas encore de rendez-vous.");
        return ListView(
          padding: const EdgeInsets.all(16),
          children: list.map((a) {
            final st = statusOf(a['status']);
            final upcoming = '${a['date']}'.compareTo(today()) >= 0 && (a['status'] == 'pending' || a['status'] == 'confirmed');
            return CardBox(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                GestureDetector(
                  onTap: () => zoomPhoto(context, a['modelPhoto']),
                  child: PhotoBox(a['modelPhoto'] as String?, width: 70, height: 92, radius: 10),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${a['salonName']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('${a['modelName']}'),
                    Muted('📅 ${prettyDate(a['date'])} à ${a['time']}'),
                    Text(a['price'] != null ? money(a['price']) : 'Prix à confirmer par le salon',
                        style: const TextStyle(color: C.primary, fontWeight: FontWeight.w700)),
                    if ('${a['salonMessage'] ?? ''}'.isNotEmpty)
                      Text('💬 ${a['salonMessage']}', style: const TextStyle(fontStyle: FontStyle.italic)),
                    const SizedBox(height: 6),
                    Row(children: [
                      Badge2(st.label, color: st.color),
                      const Spacer(),
                      if (upcoming) Btn('Annuler', small: true, kind: BtnKind.outline, onPressed: () => _cancel(a)),
                    ]),
                  ]),
                ),
              ]),
            );
          }).toList(),
        );
      },
    );
  }
}
