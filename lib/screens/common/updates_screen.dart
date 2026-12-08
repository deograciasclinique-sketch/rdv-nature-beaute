import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

/// Document Firestore "config/app" géré par l'administrateur
Stream<J> configStream() =>
    db.collection('config').doc('app').snapshots().map((s) => s.data() ?? <String, dynamic>{}).handleError((_) {});

String? _version;
Future<String> appVersion() async {
  if (_version != null) return _version!;
  try {
    _version = (await PackageInfo.fromPlatform()).version;
  } catch (_) {
    _version = '1.0.0';
  }
  return _version!;
}

/// Ligne de menu « Mises à jour » qui signale une nouvelle version
class UpdatesMenuTile extends StatelessWidget {
  const UpdatesMenuTile({super.key});
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: appVersion(),
      builder: (c, v) => StreamBuilder<J>(
        stream: configStream(),
        builder: (c, s) {
          final cur = v.data ?? '1.0.0';
          final latest = '${s.data?['latestVersion'] ?? ''}';
          final upd = latest.isNotEmpty && isNewer(cur, latest);
          return MenuTile(
            icon: '🔄',
            title: upd ? 'Mises à jour (nouvelle version !)' : 'Mises à jour',
            sub: 'Version $cur',
            color: upd ? C.primary : null,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UpdatesScreen())),
          );
        },
      ),
    );
  }
}

class UpdatesScreen extends StatelessWidget {
  const UpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mises à jour')),
      body: FutureBuilder<String>(
        future: appVersion(),
        builder: (c, v) => StreamBuilder<J>(
          stream: configStream(),
          builder: (c, s) {
            final cfg = s.data ?? {};
            final cur = v.data ?? '1.0.0';
            final latest = '${cfg['latestVersion'] ?? ''}';
            final notes = '${cfg['updateNotes'] ?? ''}';
            final apk = '${cfg['apkUrl'] ?? ''}';
            final admin = '${cfg['adminWhatsapp'] ?? ''}';
            final upd = latest.isNotEmpty && isNewer(cur, latest);
            return ListView(padding: const EdgeInsets.all(16), children: [
              CardBox(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Muted('Version installée'),
                  Text(cur, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: C.text)),
                ]),
              ),
              if (upd)
                CardBox(
                  color: C.primary,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('🚀 Nouvelle version $latest disponible',
                        style: const TextStyle(color: C.accent, fontWeight: FontWeight.w900, fontSize: 16)),
                    if (notes.isNotEmpty)
                      Padding(padding: const EdgeInsets.only(top: 8), child: Text(notes, style: const TextStyle(color: Colors.white, height: 1.4))),
                    if (apk.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Btn('Télécharger la mise à jour', kind: BtnKind.accent, onPressed: () => openUrl(apk)),
                    ],
                  ]),
                )
              else
                const CardBox(
                  color: Color(0xFFE9F7EF),
                  child: Text('✅ Votre application est à jour.', style: TextStyle(color: C.success, fontWeight: FontWeight.w800)),
                ),
              if (!upd && notes.isNotEmpty)
                CardBox(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Nouveautés', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(notes, style: const TextStyle(height: 1.4)),
                  ]),
                ),
              if (admin.isNotEmpty)
                Btn('💬 Aide / suggestion sur WhatsApp', kind: BtnKind.outline, onPressed: () => openWhatsApp(admin)),
            ]);
          },
        ),
      ),
    );
  }
}
