import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme.dart';

typedef J = Map<String, dynamic>;

final db = FirebaseFirestore.instance;

J docMap(DocumentSnapshot<J> d) => {'id': d.id, ...?d.data()};

num numOf(dynamic v) => v is num ? v : (num.tryParse('$v') ?? 0);
int digitsInt(String s) => int.tryParse(s.replaceAll(RegExp(r'\D'), '')) ?? 0;
String digits(String s) => s.replaceAll(RegExp(r'\D'), '');

String money(dynamic n) {
  final v = numOf(n).round();
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}$b F';
}

// ---------- Dates ----------
String two(int n) => n.toString().padLeft(2, '0');
String ymd(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
String today() => ymd(DateTime.now());
DateTime parseYmd(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

/// Jour de la semaine "à la JavaScript" : 0 = dimanche … 6 = samedi
/// (même convention que la version Expo, les données restent compatibles)
int jsDay(DateTime d) => d.weekday % 7;

const joursCourts = ['Dim', 'Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam'];
const joursLongs = ['Dimanche', 'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi'];
const moisCourts = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
const moisLongs = ['Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin', 'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'];

String prettyDate(String s) {
  final d = parseYmd(s);
  return '${joursCourts[jsDay(d)]} ${d.day} ${moisCourts[d.month - 1]}';
}

String frDate(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';

class Period {
  final String start, end, label;
  const Period(this.start, this.end, this.label);
}

/// kind : 'day' | 'week' | 'month' ; offset 0 = période actuelle, -1 = précédente…
Period periodRange(String kind, int offset) {
  final now = DateTime.now();
  if (kind == 'day') {
    final d = DateTime(now.year, now.month, now.day + offset);
    final label = offset == 0 ? "Aujourd'hui" : offset == -1 ? 'Hier' : prettyDate(ymd(d));
    return Period(ymd(d), ymd(d), label);
  }
  if (kind == 'week') {
    final dow = now.weekday - 1; // lundi = 0
    final start = DateTime(now.year, now.month, now.day - dow + offset * 7);
    final end = DateTime(start.year, start.month, start.day + 6);
    return Period(ymd(start), ymd(end), 'Du ${prettyDate(ymd(start))} au ${prettyDate(ymd(end))}');
  }
  final start = DateTime(now.year, now.month + offset, 1);
  final end = DateTime(start.year, start.month + 1, 0);
  return Period(ymd(start), ymd(end), '${moisLongs[start.month - 1]} ${start.year}');
}

int toMinutes(String hhmm) {
  final p = hhmm.split(':');
  return (int.tryParse(p[0]) ?? 0) * 60 + (p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
}

String fromMinutes(int m) => '${two(m ~/ 60)}:${two(m % 60)}';

// ---------- GPS ----------
double? distanceKm(J? a, J? b) {
  if (a == null || b == null || a['lat'] == null || b['lat'] == null) return null;
  const r = 6371.0;
  double rad(num x) => x * math.pi / 180;
  final dLat = rad(numOf(b['lat']) - numOf(a['lat']));
  final dLng = rad(numOf(b['lng']) - numOf(a['lng']));
  final x = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(numOf(a['lat']))) * math.cos(rad(numOf(b['lat']))) * math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(x));
}

String distanceLabel(double d) => d < 1 ? '${(d * 1000).round()} m' : '${d.toStringAsFixed(1)} km';

String? mapsLink(dynamic loc) {
  if (loc is! Map || loc['lat'] == null) return null;
  return 'https://www.google.com/maps/dir/?api=1&destination=${loc['lat']},${loc['lng']}';
}

// ---------- Liens ----------
String waNumber(String? phone) {
  final d = digits(phone ?? '');
  return d.length > 8 ? d : '226$d';
}

Future<void> openUrl(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

Future<void> openWhatsApp(String? phone, [String? text]) =>
    openUrl('https://wa.me/${waNumber(phone)}${text != null ? '?text=${Uri.encodeComponent(text)}' : ''}');

Future<void> callPhone(String? phone) => openUrl('tel:${digits(phone ?? '')}');

// ---------- Abonnement ----------
DateTime? subscriptionDate(J? salon) {
  final v = salon?['subscriptionUntil'];
  if (v is Timestamp) return v.toDate();
  return null;
}

bool isSubscribed(J? salon) {
  final d = subscriptionDate(salon);
  return d != null && d.isAfter(DateTime.now());
}

/// Code d'accès du salon (donné aux clientes). Ancien repli : début de l'identifiant.
String salonCode(J salon) {
  final c = salon['code'];
  if (c is String && c.isNotEmpty) return c;
  final id = '${salon['id'] ?? ''}';
  return id.substring(0, math.min(6, id.length)).toUpperCase();
}

// ---------- Photos (compressées puis stockées en texte dans Firestore) ----------
Future<String?> pickPhoto(ImageSource source) async {
  final x = await ImagePicker().pickImage(source: source, maxWidth: 720, imageQuality: 55);
  if (x == null) return null;
  final bytes = await x.readAsBytes();
  return 'data:image/jpeg;base64,${base64Encode(bytes)}';
}

/// Choisit plusieurs photos de la galerie d'un coup, compressées en texte.
Future<List<String>> pickPhotos() async {
  final xs = await ImagePicker().pickMultiImage(maxWidth: 720, imageQuality: 55);
  final out = <String>[];
  for (final x in xs) {
    final bytes = await x.readAsBytes();
    out.add('data:image/jpeg;base64,${base64Encode(bytes)}');
  }
  return out;
}

Future<String?> askPhoto(BuildContext context) async {
  final src = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(
          padding: EdgeInsets.all(14),
          child: Text('Ajouter une photo', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ),
        ListTile(
          leading: const Text('🖼️', style: TextStyle(fontSize: 24)),
          title: const Text('Galerie du téléphone'),
          onTap: () => Navigator.pop(c, ImageSource.gallery),
        ),
        ListTile(
          leading: const Text('📷', style: TextStyle(fontSize: 24)),
          title: const Text('Prendre une photo'),
          onTap: () => Navigator.pop(c, ImageSource.camera),
        ),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (src == null) return null;
  try {
    return await pickPhoto(src);
  } catch (e) {
    if (context.mounted) toast(context, 'Erreur photo : $e');
    return null;
  }
}

final Map<int, Uint8List> _photoCache = {};
Uint8List? photoBytes(String? uri) {
  if (uri == null || uri.isEmpty) return null;
  final key = Object.hash(uri.length, uri.hashCode);
  final hit = _photoCache[key];
  if (hit != null) return hit;
  try {
    final i = uri.indexOf(',');
    final bytes = base64Decode(i >= 0 ? uri.substring(i + 1) : uri);
    if (_photoCache.length > 300) _photoCache.clear();
    _photoCache[key] = bytes;
    return bytes;
  } catch (_) {
    return null;
  }
}

// ---------- Messages ----------
void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> confirmDialog(BuildContext context, String title, String message,
    {String ok = 'Oui', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: message.isEmpty ? null : Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Non')),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok, style: TextStyle(color: danger ? C.danger : C.primary, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return r ?? false;
}

// ---------- Constantes ----------
class StatusInfo {
  final String label;
  final Color color;
  const StatusInfo(this.label, this.color);
}

const statusInfo = {
  'pending': StatusInfo('En attente', C.warning),
  'confirmed': StatusInfo('Confirmé', C.info),
  'done': StatusInfo('Terminé', C.success),
  'cancelled': StatusInfo('Annulé', C.danger),
  'refused': StatusInfo('Refusé', C.danger),
};

StatusInfo statusOf(dynamic s) => statusInfo[s] ?? statusInfo['pending']!;

const payModes = ['Espèces', 'Orange Money', 'Moov Money', 'Wave'];
const categories = ['Tresses', 'Tissage', 'Perruque', 'Coupe', 'Défrisage', 'Coloration', 'Soins', 'Ongles', 'Maquillage', 'Autre'];

/// Compare deux versions "1.2.0" : vrai si b est plus récente que a
bool isNewer(String a, String b) {
  List<int> p(String v) => v.split('.').map((x) => int.tryParse(x) ?? 0).toList();
  final pa = p(a), pb = p(b);
  for (var i = 0; i < math.max(pa.length, pb.length); i++) {
    final x = i < pa.length ? pa[i] : 0, y = i < pb.length ? pb[i] : 0;
    if (y > x) return true;
    if (y < x) return false;
  }
  return false;
}
