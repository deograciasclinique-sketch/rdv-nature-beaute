import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils.dart';

/// Messagerie entre une cliente et son salon, et annonces du salon à toutes ses clientes.
///
/// Structure Firestore :
///   salons/{salonId}/threads/{clientId}                → résumé de la conversation
///   salons/{salonId}/threads/{clientId}/messages/{id}  → chaque message
///   salons/{salonId}/annonces/{id}                     → messages du salon à toutes les clientes

DocumentReference<J> threadRef(String salonId, String clientId) =>
    db.collection('salons').doc(salonId).collection('threads').doc(clientId);

CollectionReference<J> messagesRef(String salonId, String clientId) =>
    threadRef(salonId, clientId).collection('messages');

/// Envoie un message. [from] vaut 'client' ou 'salon'.
Future<void> sendMessage({
  required String salonId,
  required String clientId,
  required String from,
  required String text,
  String clientName = '',
  String clientPhone = '',
}) async {
  final t = text.trim();
  if (t.isEmpty) return;
  final bool fromClient = from == 'client';
  await messagesRef(salonId, clientId).add({
    'from': from,
    'text': t,
    'createdAt': FieldValue.serverTimestamp(),
  });
  final update = <String, dynamic>{
    'lastText': t,
    'lastFrom': from,
    'lastAt': FieldValue.serverTimestamp(),
    // le message n'est pas lu par l'autre côté
    if (fromClient) 'unreadForSalon': FieldValue.increment(1) else 'unreadForClient': FieldValue.increment(1),
  };
  if (clientName.isNotEmpty) update['clientName'] = clientName;
  if (clientPhone.isNotEmpty) update['clientPhone'] = clientPhone;
  await threadRef(salonId, clientId).set(update, SetOptions(merge: true));
}

/// Remet à zéro le compteur de non-lus d'un côté ('salon' ou 'client').
Future<void> markThreadRead(String salonId, String clientId, String side) async {
  try {
    await threadRef(salonId, clientId).set(
      {side == 'salon' ? 'unreadForSalon' : 'unreadForClient': 0},
      SetOptions(merge: true),
    );
  } catch (_) {}
}

/// Les messages d'une conversation, du plus ancien au plus récent.
Stream<List<J>> messagesStream(String salonId, String clientId) => messagesRef(salonId, clientId)
    .orderBy('createdAt')
    .snapshots()
    .map((s) => s.docs.map(docMap).toList());

/// Toutes les conversations d'un salon, la plus récente en premier.
Stream<List<J>> salonThreadsStream(String salonId) => db
    .collection('salons')
    .doc(salonId)
    .collection('threads')
    .orderBy('lastAt', descending: true)
    .snapshots()
    .map((s) => s.docs.map(docMap).toList());

/// Le résumé d'une conversation (pour le badge de non-lus côté cliente).
Stream<J?> threadStream(String salonId, String clientId) =>
    threadRef(salonId, clientId).snapshots().map((s) => s.exists ? docMap(s) : null);

// ---------- Annonces du salon à toutes ses clientes ----------

Future<void> sendAnnonce(String salonId, String text) async {
  final t = text.trim();
  if (t.isEmpty) return;
  await db.collection('salons').doc(salonId).collection('annonces').add({
    'text': t,
    'createdAt': FieldValue.serverTimestamp(),
  });
}

Future<void> deleteAnnonce(String salonId, String id) =>
    db.collection('salons').doc(salonId).collection('annonces').doc(id).delete();

Stream<List<J>> annoncesStream(String salonId) => db
    .collection('salons')
    .doc(salonId)
    .collection('annonces')
    .orderBy('createdAt', descending: true)
    .limit(50)
    .snapshots()
    .map((s) => s.docs.map(docMap).toList());
