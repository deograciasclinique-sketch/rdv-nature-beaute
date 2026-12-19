import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../services/chat.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';
import '../common/chat_screen.dart';

/// Côté salon : la liste des conversations avec les clientes, et l'envoi d'une
/// annonce à toutes les clientes d'un coup.
class SalonMessagesScreen extends StatelessWidget {
  const SalonMessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final salon = context.read<AppState>().salon!;
    final salonId = '${salon['id']}';
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.campaign_rounded),
        label: const Text('Écrire à toutes', style: TextStyle(fontWeight: FontWeight.w800)),
        onPressed: () => _broadcast(context, salonId, '${salon['name']}'),
      ),
      body: StreamBuilder<List<J>>(
        stream: salonThreadsStream(salonId),
        builder: (c, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final threads = snap.data!;
          return ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 90), children: [
            const Muted('Vos clientes peuvent vous écrire dans l\'application. Répondez-leur ici, '
                'ou envoyez une annonce à toutes vos clientes avec le bouton « Écrire à toutes ».'),
            const SizedBox(height: 8),
            if (threads.isEmpty) const EmptyState('Aucun message pour le moment.'),
            ...threads.map((t) {
              final unread = numOf(t['unreadForSalon']).round();
              final clientId = '${t['id']}';
              final name = '${t['clientName'] ?? ''}'.trim().isEmpty ? 'Cliente' : '${t['clientName']}';
              return CardBox(
                margin: const EdgeInsets.only(bottom: 8),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      salonId: salonId,
                      clientId: clientId,
                      side: 'salon',
                      title: name,
                      clientName: '${t['clientName'] ?? ''}',
                      clientPhone: '${t['clientPhone'] ?? ''}',
                    ),
                  ),
                ),
                child: Row(children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: C.pink, shape: BoxShape.circle),
                    child: Text(name.characters.first.toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w900, color: C.primary, fontSize: 18)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('${t['lastFrom'] == 'salon' ? 'Vous : ' : ''}${t['lastText'] ?? ''}',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 13)),
                    ]),
                  ),
                  if (unread > 0)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.all(7),
                      decoration: const BoxDecoration(color: C.danger, shape: BoxShape.circle),
                      child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                    ),
                ]),
              );
            }),
          ]);
        },
      ),
    );
  }

  Future<void> _broadcast(BuildContext context, String salonId, String salonName) async {
    final ctrl = TextEditingController();
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.bg,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => Padding(
        padding: EdgeInsets.only(left: 16, right: 16, top: 4, bottom: MediaQuery.of(c).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('📣 Annonce à toutes vos clientes', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          const SizedBox(height: 4),
          const Muted('Toutes les clientes de votre salon verront ce message dans l\'application (promo, horaire, nouveauté…).', size: 12.5),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            minLines: 3,
            maxLines: 6,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'ex : Chères clientes, ce samedi -20 % sur les tresses !',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          Btn('Envoyer l\'annonce', onPressed: () async {
            if (ctrl.text.trim().isEmpty) return;
            await sendAnnonce(salonId, ctrl.text.trim());
            if (c.mounted) Navigator.pop(c, true);
          }),
        ]),
      ),
    );
    if (sent == true && context.mounted) toast(context, 'Annonce envoyée à vos clientes 📣');
  }
}
