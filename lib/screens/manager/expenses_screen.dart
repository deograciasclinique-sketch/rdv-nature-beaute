import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

const _types = ['Loyer', 'Électricité', 'Eau', 'Salaire', 'Achat produits', 'Transport', 'Publicité', 'Autre'];

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String _label = 'Loyer';
  final _detail = TextEditingController();
  final _amount = TextEditingController();
  late final CollectionReference<J> _col;
  late final Stream<QuerySnapshot<J>> _stream;
  final _month = periodRange('month', 0);

  @override
  void initState() {
    super.initState();
    _col = db.collection('salons').doc(context.read<AppState>().salon!['id']).collection('expenses');
    _stream = _col.where('date', isGreaterThanOrEqualTo: _month.start).where('date', isLessThanOrEqualTo: _month.end).snapshots();
  }

  Future<void> _add() async {
    final a = digitsInt(_amount.text);
    if (a <= 0) {
      toast(context, 'Entrez le montant.');
      return;
    }
    await _col.add({'label': _label, 'detail': _detail.text.trim(), 'amount': a, 'date': today(), 'createdAt': FieldValue.serverTimestamp()});
    _amount.clear();
    _detail.clear();
    if (mounted) toast(context, 'Dépense ajoutée');
  }

  Future<void> _remove(J e) async {
    if (await confirmDialog(context, 'Supprimer cette dépense ?', '${e['label']} – ${money(e['amount'])}', ok: 'Supprimer', danger: true)) {
      await _col.doc(e['id']).delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dépenses')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Label('Type de dépense'),
        Wrap(children: _types.map((t) => SelChip(t, selected: _label == t, onTap: () => setState(() => _label = t))).toList()),
        const SizedBox(height: 6),
        Field(label: 'Détail (facultatif)', controller: _detail),
        Field(label: 'Montant (F)', controller: _amount, keyboard: TextInputType.number),
        Btn('Ajouter la dépense', onPressed: _add),
        StreamBuilder<QuerySnapshot<J>>(
          stream: _stream,
          builder: (c, snap) {
            final list = (snap.data?.docs ?? []).map(docMap).toList()..sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
            final total = list.fold<num>(0, (t, e) => t + numOf(e['amount']));
            return Column(children: [
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: Text(_month.label, style: const TextStyle(fontWeight: FontWeight.w800))),
                Text(money(total), style: const TextStyle(fontWeight: FontWeight.w900, color: C.danger)),
              ]),
              const SizedBox(height: 8),
              ...list.map((e) => CardBox(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    onTap: () => _remove(e),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${e['label']}${'${e['detail'] ?? ''}'.isNotEmpty ? ' – ${e['detail']}' : ''}',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          Muted(prettyDate(e['date']), size: 12),
                        ]),
                      ),
                      Text(money(e['amount']), style: const TextStyle(fontWeight: FontWeight.w800, color: C.danger)),
                    ]),
                  )),
            ]);
          },
        ),
      ]),
    );
  }
}
