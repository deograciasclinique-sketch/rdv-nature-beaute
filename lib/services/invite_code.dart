import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import 'salon_code.dart';

/// Lien d'installation à partager (une seule page pour Android et iPhone).
/// Avec ?code=XXXXXX, le code du salon est rempli automatiquement chez la cliente.
const installPath = '/installer/';

String? _found;
bool _searched = false;

/// Retrouve le code du salon apporté par le lien d'installation :
/// - version web (iPhone) : https://…/?code=K7M2QX
/// - APK (Android) : la page d'installation a copié « RDV-K7M2QX » dans le presse-papiers.
Future<String?> findInviteCode() async {
  if (_searched) return _found;
  _searched = true;
  if (kIsWeb) {
    final c = normalizeCode(Uri.base.queryParameters['code'] ?? '');
    if (c.length == codeLength) return _found = c;
    return null; // sur le web, pas de presse-papiers (Safari afficherait « Coller »)
  }
  try {
    final t = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    final m = RegExp(r'RDV-([A-Z0-9]{6})').firstMatch(t.toUpperCase());
    if (m != null) _found = m.group(1);
  } catch (_) {}
  return _found;
}
