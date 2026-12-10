import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../utils.dart';
import 'notif_service.dart';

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

  AppState() {
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onAuth);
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
