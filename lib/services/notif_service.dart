import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../theme.dart';
import '../utils.dart';

/// Notifications sonores :
///  • Salon : nouvelle demande de RDV / commande avec photo, annulation par la cliente
///  • Cliente : RDV confirmé, refusé, terminé
///  • Cliente : rappels programmés la veille à 18 h et 2 h avant le RDV
class NotifService {
  NotifService._();
  static final instance = NotifService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  StreamSubscription<QuerySnapshot<J>>? _sub;
  String? _key;
  bool _firstSnapshot = true;
  final Map<String, String> _lastStatus = {};
  int _counter = 0;

  static const _channel = AndroidNotificationChannel(
    'rdv',
    'Rendez-vous',
    description: 'Alertes de rendez-vous et rappels',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          'rdv',
          'Rendez-vous',
          channelDescription: 'Alertes de rendez-vous et rappels',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          color: C.primary,
        ),
      );

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Africa/Ouagadougou'));
      await _plugin.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      );
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(_channel);
      await android?.requestNotificationsPermission();
    } catch (_) {}
  }

  Future<void> show(String title, String body) async {
    try {
      _counter = (_counter + 1) % 1000;
      await _plugin.show(900000 + _counter, title, body, _details);
    } catch (_) {}
  }

  /// Surveille les rendez-vous de l'utilisateur et sonne à chaque changement.
  void watch(String uid, String role) {
    final key = '$role:$uid';
    if (key == _key) return;
    stop();
    _key = key;
    _firstSnapshot = true;
    final field = role == 'manager' ? 'salonOwnerId' : 'clientId';
    _sub = db.collection('appointments').where(field, isEqualTo: uid).snapshots().listen((snap) {
      for (final ch in snap.docChanges) {
        final a = docMap(ch.doc);
        final id = a['id'] as String;
        final status = '${a['status']}';
        final before = _lastStatus[id];
        _lastStatus[id] = status;
        if (_firstSnapshot) continue;
        final txt = '${a['modelName']} – ${prettyDate('${a['date']}')} à ${a['time']}';
        if (role == 'manager') {
          if (ch.type == DocumentChangeType.added && status == 'pending') {
            show(a['type'] == 'custom' ? '📸 Nouvelle commande avec photo !' : '🔔 Nouvelle demande de rendez-vous',
                '${a['clientName']} – $txt');
          } else if (ch.type == DocumentChangeType.modified && before != status && status == 'cancelled') {
            show('🚫 Rendez-vous annulé par la cliente', '${a['clientName']} – $txt');
          }
        } else if (ch.type == DocumentChangeType.modified && before != status) {
          if (status == 'confirmed') {
            final prix = a['price'] != null ? ' · ${money(a['price'])}' : '';
            final msg = (a['salonMessage'] ?? '').toString().isNotEmpty ? ' · ${a['salonMessage']}' : '';
            show('✅ Rendez-vous confirmé – ${a['salonName']}', '$txt$prix$msg');
          } else if (status == 'refused') {
            show('❌ ${a['salonName']} : rendez-vous non disponible', '$txt. Choisissez un autre créneau.');
          } else if (status == 'done') {
            show('💖 Merci pour votre visite chez ${a['salonName']} !', 'À très bientôt.');
          }
        }
      }
      _firstSnapshot = false;
      if (role == 'client') {
        syncReminders(snap.docs.map(docMap).toList());
      }
    }, onError: (_) {});
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _key = null;
    _lastStatus.clear();
  }

  // ---------- Rappels programmés ----------
  static const _prefsKey = 'rdv_reminders_v1';

  int _idFor(String apId, int n) => ((apId.hashCode & 0x0FFFFFFF) * 2 + n) % 800000000;

  Future<void> syncReminders(List<J> appointments) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final Map<String, dynamic> map = jsonDecode(prefs.getString(_prefsKey) ?? '{}');
      final keep = <String, String>{};
      final now = DateTime.now();

      for (final a in appointments) {
        final id = a['id'] as String;
        final sig = '${a['date']} ${a['time']}';
        final wanted = a['status'] == 'confirmed';
        final existing = map[id] as String?;

        if (existing != null && (!wanted || existing != sig)) {
          await _plugin.cancel(_idFor(id, 0));
          await _plugin.cancel(_idFor(id, 1));
        }
        if (!wanted) continue;
        if (existing == sig) {
          keep[id] = sig;
          continue;
        }

        final p = '${a['time']}'.split(':');
        final d = parseYmd('${a['date']}');
        final start = DateTime(d.year, d.month, d.day, int.tryParse(p[0]) ?? 0, p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
        final veille = DateTime(d.year, d.month, d.day - 1, 18, 0);
        final avant = start.subtract(const Duration(hours: 2));

        final plan = [
          [veille, '📅 Demain à ${a['time']} chez ${a['salonName']}', '${a['modelName']} – n\'oubliez pas votre rendez-vous !'],
          [avant, '⏰ Rendez-vous dans 2 heures', '${a['salonName']} à ${a['time']} (${a['modelName']}). Ouvrez l\'app pour l\'itinéraire.'],
        ];
        for (var i = 0; i < plan.length; i++) {
          final when = plan[i][0] as DateTime;
          if (when.isAfter(now.add(const Duration(minutes: 1)))) {
            await _plugin.zonedSchedule(
              _idFor(id, i),
              plan[i][1] as String,
              plan[i][2] as String,
              tz.TZDateTime.from(when, tz.local),
              _details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
            );
          }
        }
        keep[id] = sig;
      }
      await prefs.setString(_prefsKey, jsonEncode(keep));
    } catch (_) {}
  }
}
