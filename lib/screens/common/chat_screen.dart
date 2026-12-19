import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/chat.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

/// Conversation entre une cliente et son salon. [side] vaut 'client' ou 'salon' :
/// c'est le côté qui écrit depuis cet écran.
class ChatScreen extends StatefulWidget {
  final String salonId;
  final String clientId;
  final String side; // 'client' ou 'salon'
  final String title; // nom affiché en haut (le salon pour la cliente, la cliente pour le salon)
  final String clientName;
  final String clientPhone;
  const ChatScreen({
    super.key,
    required this.salonId,
    required this.clientId,
    required this.side,
    required this.title,
    this.clientName = '',
    this.clientPhone = '',
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;
  int _seen = -1;

  @override
  void initState() {
    super.initState();
    markThreadRead(widget.salonId, widget.clientId, widget.side);
  }

  Future<void> _send() async {
    final t = _text.text.trim();
    if (t.isEmpty || _sending) return;
    setState(() => _sending = true);
    _text.clear();
    try {
      await sendMessage(
        salonId: widget.salonId,
        clientId: widget.clientId,
        from: widget.side,
        text: t,
        clientName: widget.clientName,
        clientPhone: widget.clientPhone,
      );
    } catch (e) {
      if (mounted) {
        toast(context, 'Message non envoyé : $e');
        _text.text = t;
      }
    }
    if (mounted) setState(() => _sending = false);
    // laisser Firestore pousser le message, puis descendre en bas
    await Future.delayed(const Duration(milliseconds: 300));
    if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  String _heure(dynamic ts) {
    if (ts is! Timestamp) return '';
    final d = ts.toDate();
    return '${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final mine = widget.side;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(children: [
        Expanded(
          child: StreamBuilder<List<J>>(
            stream: messagesStream(widget.salonId, widget.clientId),
            builder: (c, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final msgs = snap.data!;
              // marquer lu quand de nouveaux messages arrivent (une fois par changement)
              if (msgs.length != _seen) {
                _seen = msgs.length;
                markThreadRead(widget.salonId, widget.clientId, widget.side);
              }
              if (msgs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(30),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('💬', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 10),
                      Muted(
                        widget.side == 'client'
                            ? 'Écrivez à votre salon : une question, un modèle, une heure…'
                            : 'Écrivez à votre cliente : confirmation, conseil, rappel…',
                        size: 13,
                      ),
                    ]),
                  ),
                );
              }
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
              });
              return ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(14),
                itemCount: msgs.length,
                itemBuilder: (_, i) {
                  final m = msgs[i];
                  final isMine = m['from'] == mine;
                  return Align(
                    alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                      decoration: BoxDecoration(
                        color: isMine ? C.primary : Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(16),
                          topRight: const Radius.circular(16),
                          bottomLeft: Radius.circular(isMine ? 16 : 4),
                          bottomRight: Radius.circular(isMine ? 4 : 16),
                        ),
                        boxShadow: C.shadow,
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${m['text']}', style: TextStyle(color: isMine ? Colors.white : C.text, fontSize: 15, height: 1.3)),
                        const SizedBox(height: 2),
                        Text(_heure(m['createdAt']),
                            style: TextStyle(color: isMine ? Colors.white70 : C.muted, fontSize: 10.5)),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, -2))]),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Votre message…',
                    filled: true,
                    fillColor: C.bg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _send,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(gradient: C.brand, shape: BoxShape.circle),
                  child: _sending
                      ? const Padding(padding: EdgeInsets.all(14), child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
