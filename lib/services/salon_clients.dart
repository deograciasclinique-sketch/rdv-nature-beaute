import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils.dart';

/// Fiche « cliente » visible par le salon : salons/{salonId}/clients/{uid}.
/// Écrite par la cliente elle-même (inscription, saisie du code, ouverture de l'app).
CollectionReference<J> salonClients(String salonId) => db.collection('salons').doc(salonId).collection('clients');

/// Inscrit (ou met à jour) la cliente dans la liste de son salon.
Future<void> registerSalonClient({required String salonId, required String uid, required String name, required String phone}) async {
  final ref = salonClients(salonId).doc(uid);
  final snap = await ref.get();
  await ref.set({
    'uid': uid,
    'name': name,
    'phone': phone,
    'lastSeen': FieldValue.serverTimestamp(),
    if (!snap.exists) 'joinedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
}

/// Retire la cliente de la liste de son ancien salon (changement de code).
Future<void> leaveSalon(String salonId, String uid) => salonClients(salonId).doc(uid).delete();

bool _synced = false;

/// À l'ouverture de l'app : ajoute les clientes déjà inscrites avant cette fonction (une fois par session).
Future<void> syncSalonClient(J? profile, String? uid) async {
  if (_synced || profile == null || uid == null) return;
  final salonId = profile['homeSalonId'] as String?;
  if (salonId == null || profile['role'] == 'manager') return;
  _synced = true;
  try {
    await registerSalonClient(salonId: salonId, uid: uid, name: '${profile['name'] ?? ''}', phone: '${profile['phone'] ?? ''}');
  } catch (_) {
    _synced = false;
  }
}
