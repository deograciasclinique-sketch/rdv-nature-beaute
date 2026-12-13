import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/salon_clients.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

DateTime? _date(dynamic v) => v is Timestamp ? v.toDate() : null;

String _fmt(DateTime? d) => d == null ? '' : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Carte du Bilan : nombre de clientes inscrites avec le code du salon.
class ClientsCard extends StatelessWidget {
  final J salon;
  const ClientsCard({super.key, required this.salon});
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<J>>(
      stream: salonClients('${salon['id']}').snapshots(),
      builder: (c, snap) {
        final docs = snap.data?.docs ?? const [];
        final weekAgo = DateTime.now().subtract(const Duration(days: 7));
        final fresh = docs.where((d) => (_date(d.data()['joinedAt']) ?? DateTime(2000)).isAfter(weekAgo)).length;
        return CardBox(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ClientsScreen(salon: salon))),
          child: Row(children: [
            const Text('👩🏾', style: TextStyle(fontSize: 30)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(snap.hasError ? 'Mes clientes' : '${docs.length} cliente(s) inscrite(s)',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                Text(snap.hasError ? 'Règles Firebase à mettre à jour' : fresh > 0 ? '🎉 $fresh nouvelle(s) cette semaine' : 'Avec le code de votre salon',
                    style: const TextStyle(color: C.muted, fontSize: 13)),
              ]),
            ),
            const Icon(Icons.chevron_right, color: C.primary),
          ]),
        );
      },
    );
  }
}

/// Liste des clientes du salon (inscrites avec son code).
class ClientsScreen extends StatefulWidget {
  final J salon;
  const ClientsScreen({super.key, required this.salon});
  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes clientes')),
      body: StreamBuilder<QuerySnapshot<J>>(
        stream: salonClients('${widget.salon['id']}').snapshots(),
        builder: (c, snap) {
          if (snap.hasError) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Muted('Impossible de lire la liste. Demandez à l\'administrateur de mettre à jour les règles Firebase.'),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final q = _q.toLowerCase();
          final list = snap.data!.docs.map(docMap).where((d) => q.isEmpty || '${d['name']} ${d['phone']}'.toLowerCase().contains(q)).toList()
            ..sort((a, b) => (_date(b['joinedAt']) ?? DateTime(2000)).compareTo(_date(a['joinedAt']) ?? DateTime(2000)));
          return ListView(padding: const EdgeInsets.all(16), children: [
            Muted('${snap.data!.docs.length} cliente(s) ont installé l\'application avec votre code.'),
            const SizedBox(height: 8),
            TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Rechercher (nom ou téléphone)'),
              onChanged: (v) => setState(() => _q = v),
            ),
            const SizedBox(height: 10),
            if (list.isEmpty)
              const EmptyState('Aucune cliente pour le moment. Partagez votre lien ou votre affiche QR depuis la carte « Code de votre salon ».'),
            ...list.map((d) => CardBox(
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${d['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        Muted('📞 ${d['phone']}  ·  inscrite le ${_fmt(_date(d['joinedAt']))}', size: 12),
                        if (_date(d['lastSeen']) != null) Muted('Dernière visite de l\'app : ${_fmt(_date(d['lastSeen']))}', size: 12),
                      ]),
                    ),
                    IconButton(
                      tooltip: 'WhatsApp',
                      icon: const Text('💬', style: TextStyle(fontSize: 22)),
                      onPressed: () => openWhatsApp('${d['phone']}',
                          'Bonjour ${d['name']} 👋, bienvenue chez ${widget.salon['name']} ! Réservez votre prochain rendez-vous directement dans l\'application.'),
                    ),
                    IconButton(tooltip: 'Appeler', icon: const Icon(Icons.call, color: C.primary), onPressed: () => callPhone('${d['phone']}')),
                  ]),
                )),
          ]);
        },
      ),
    );
  }
}
