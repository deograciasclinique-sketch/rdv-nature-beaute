import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils.dart';

/// Code d'accès du salon : chaque salon a un code unique (ex : K7M2QX) qu'il
/// donne à ses clientes. Une cliente qui saisit ce code ne voit que ce salon.
///
/// Stockage :
///   salons/{salonId}.code        → le code
///   salonCodes/{CODE}            → { salonId, ownerId } (garantit l'unicité)

// Sans 0/O ni 1/I/L pour éviter les confusions à l'oral et à l'écrit.
const _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const codeLength = 6;

final _rnd = math.Random.secure();

String _newCode() => List.generate(codeLength, (_) => _alphabet[_rnd.nextInt(_alphabet.length)]).join();

/// Met un code saisi au bon format : majuscules, sans espaces ni tirets.
String normalizeCode(String input) => input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// Donne un code au salon s'il n'en a pas encore. Renvoie le code du salon.
Future<String> ensureSalonCode(String salonId, String ownerId) async {
  final salonRef = db.collection('salons').doc(salonId);
  for (var attempt = 0; attempt < 8; attempt++) {
    final code = _newCode();
    final codeRef = db.collection('salonCodes').doc(code);
    final result = await db.runTransaction<String?>((tx) async {
      final salon = await tx.get(salonRef);
      final existing = salon.data()?['code'];
      if (existing is String && existing.isNotEmpty) return existing;
      final taken = await tx.get(codeRef);
      if (taken.exists) return null; // code déjà pris : on en tire un autre
      tx.set(codeRef, {'salonId': salonId, 'ownerId': ownerId, 'createdAt': FieldValue.serverTimestamp()});
      tx.update(salonRef, {'code': code});
      return code;
    });
    if (result != null) return result;
  }
  throw 'Impossible de créer le code du salon. Réessayez.';
}

/// Cherche le salon correspondant à un code. Renvoie son identifiant, ou null.
Future<String?> salonIdFromCode(String input) async {
  final code = normalizeCode(input);
  if (code.length != codeLength) return null;
  final s = await db.collection('salonCodes').doc(code).get();
  return s.data()?['salonId'] as String?;
}
