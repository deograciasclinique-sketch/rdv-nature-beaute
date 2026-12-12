import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../utils.dart';
import 'notif_service.dart';
import 'salon_code.dart';

/// Message clair quand la connexion invitée échoue.
String guestErrorText(Object e) {
  if (e is FirebaseAuthException && (e.code == 'operation-not-allowed' || e.code == 'admin-restricted-operation')) {
    return "La réservation sans compte n'est pas encore activée pour ce service. "
        "Réessayez plus tard ou connectez-vous avec un compte.";
  }
  return 'Connexion impossible. Vérifiez internet puis réessayez.';
}

/// État global : utilisateur connecté, son profil et (pour un gérant) son salon.
class AppState extends ChangeNotifier {
  User? user;
  bool authLoaded = false;
  J? profile;
  J? salon;

  /// true si le salon suivi n'existe plus (ex. salon supprimé).
  bool salonMissing = false;
  String? _salonId;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<J>>? _profileSub;
  StreamSubscription<DocumentSnapshot<J>>? _salonSub;

  /// Code reçu par le lien du salon (…/?code=CODE), à appliquer dès que
  /// la cliente est connectée (compte ou invitée).
  String? pendingSalonCode;
  bool _creatingGuest = false;
  bool _applyingCode = false;

  AppState() {
    if (kIsWeb) {
      final q = Uri.base.queryParameters;
      final c = q['code'] ?? q['salon'];
      if (c != null && normalizeCode(c).length == codeLength) pendingSalonCode = normalizeCode(c);
    }
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onAuth);
  }

  /// Cliente sans compte : connexion anonyme, gardée sur ce téléphone.
  bool get isGuest => user?.isAnonymous ?? false;

  /// Abandonner le lien du salon (retour à l'écran de connexion).
  void clearPendingCode() {
    pendingSalonCode = null;
    notifyListeners();
  }

  /// Entrer comme cliente sans créer de compte.
  Future<void> continueAsGuest() async {
    await FirebaseAuth.instance.signInAnonymously();
  }

  /// Profil d'une invitée : rattachée au salon du lien, si elle en vient.
  Future<void> _createGuestProfile(String uid) async {
    String? homeSalonId;
    final code = pendingSalonCode;
    if (code != null) {
      try {
        homeSalonId = await salonIdFromCode(code);
      } catch (_) {}
      pendingSalonCode = null;
    }
    try {
      await db.collection('users').doc(uid).set({
        'name': '',
        'phone': '',
        'role': 'client',
        'salonId': null,
        'homeSalonId': homeSalonId,
        'guest': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Profil invitée non créé : $e');
    } finally {
      _creatingGuest = false;
    }
  }

  /// Cliente déjà connectée qui ouvre le lien d'un salon : on l'y emmène.
  Future<void> _applyPendingCode(String uid) async {
    final code = pendingSalonCode;
    if (code == null || _applyingCode) return;
    _applyingCode = true;
    pendingSalonCode = null;
    try {
      final id = await salonIdFromCode(code);
      if (id != null && id != profile?['homeSalonId']) {
        await db.collection('users').doc(uid).update({'homeSalonId': id});
      }
    } catch (_) {
    } finally {
      _applyingCode = false;
    }
  }

  bool get isManager {
    final p = profile;
    if (p == null) return false;
    return p['role'] == 'manager' || (p['role'] == 'admin' && p['salonId'] != null);
  }

  bool get isAdmin => profile?['role'] == 'admin';

  /// Salon de la cliente (choisi avec le code du salon), ou null.
  String? get homeSalonId => profile?['homeSalonId'] as String?;

  void _onAuth(User? u) {
    user = u;
    authLoaded = true;
    _profileSub?.cancel();
    _salonSub?.cancel();
    profile = null;
    salon = null;
    _salonId = null;
    if (u != null) {
      _profileSub = db.collection('users').doc(u.uid).snapshots().listen((s) {
        profile = s.exists ? docMap(s) : null;
        if (!s.exists && u.isAnonymous && !_creatingGuest) {
          _creatingGuest = true;
          _createGuestProfile(u.uid);
        }
        if (s.exists && pendingSalonCode != null && profile?['role'] == 'client') _applyPendingCode(u.uid);
        _watchSalon();
        notifyListeners();
        if (profile != null) NotifService.instance.watch(u.uid, isManager ? 'manager' : 'client');
      });
    } else {
      NotifService.instance.stop();
    }
    notifyListeners();
  }

  void _watchSalon() {
    // Gérant : son salon. Cliente : le salon dont elle a saisi le code.
    final id = (profile?['salonId'] ?? profile?['homeSalonId']) as String?;
    if (id == _salonId) return;
    _salonId = id;
    _salonSub?.cancel();
    salon = null;
    salonMissing = false;
    if (id == null) return;
    _salonSub = db.collection('salons').doc(id).snapshots().listen((s) {
      salon = s.exists ? docMap(s) : null;
      salonMissing = !s.exists;
      notifyListeners();
    });
  }

  Future<void> logout() async {
    NotifService.instance.stop();
    await FirebaseAuth.instance.signOut();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    _salonSub?.cancel();
    super.dispose();
  }
}
