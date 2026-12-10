import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../catalogue/shared_catalogue.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

/// Réservé au propriétaire de la plateforme (rôle "admin" dans Firestore)
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  String _tab = 'salons';
  final _search = TextEditingController();
  final _stream = db.collection('salons').snapshots();
  final _f = {
    'adminWhatsapp': TextEditingController(),
    'payOrange': TextEditingController(),
    'payMoov': TextEditingController(),
    'payWave': TextEditingController(),
    'latestVersion': TextEditingController(),
    'apkUrl': TextEditingController(),
    'updateNotes': TextEditingController(),
  };
  bool _cfgLoaded = false;

  @override
  void initState() {
    super.initState();
    db.collection('config').doc('app').get().then((s) {
      final d = s.data() ?? {};
      for (final e in _f.entries) {
        e.value.text = '${d[e.key] ?? ''}';
      }
      if (mounted) setState(() => _cfgLoaded = true);
    }).catchError((_) {
      if (mounted) setState(() => _cfgLoaded = true);
    });
  }

  Future<void> _extend(J salon, int months) async {
    if (!await confirmDialog(context, "Prolonger l'abonnement ?", '${salon['name']} : +$months mois (${money(subscriptionPrice * months)})')) return;
    final base = isSubscribed(salon) ? subscriptionDate(salon)! : DateTime.now();
    final d = DateTime(base.year, base.month + months, base.day, base.hour, base.minute);
    await db.collection('salons').doc(salon['id']).update({'subscriptionUntil': Timestamp.fromDate(d)});
    if (mounted) toast(context, 'Abonnement prolongé jusqu\'au ${frDate(d)}');
  }

  Future<void> _saveCfg() async {
    await db.collection('config').doc('app').set({for (final e in _f.entries) e.key: e.value.text.trim()}, SetOptions(merge: true));
    if (mounted) toast(context, 'Configuration enregistrée ✅');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Administration')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(children: [
          SelChip('Salons', selected: _tab == 'salons', onTap: () => setState(() => _tab = 'salons')),
          SelChip('Catalogue', selected: _tab == 'catalogue', onTap: () => setState(() => _tab = 'catalogue')),
          SelChip('Paramètres', selected: _tab == 'cfg', onTap: () => setState(() => _tab = 'cfg')),
        ]),
        if (_tab == 'catalogue') const CatalogueModeration(),
        if (_tab == 'salons')
          StreamBuilder<QuerySnapshot<J>>(
            stream: _stream,
            builder: (c, snap) {
              final all = (snap.data?.docs ?? []).map(docMap).toList();
              final q = _search.text.trim().toLowerCase();
              final list = all
                  .where((x) => q.isEmpty || '${x['name']} ${x['city']} ${x['phone']} ${salonCode(x)}'.toLowerCase().contains(q))
                  .toList()
                ..sort((a, b) => (subscriptionDate(a) ?? DateTime(2000)).compareTo(subscriptionDate(b) ?? DateTime(2000)));
              final actifs = all.where(isSubscribed).length;
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                CardBox(
                  color: C.primary,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Salons inscrits : ${all.length} · abonnés actifs : $actifs', style: const TextStyle(color: Colors.white)),
                    Text('${money(actifs * subscriptionPrice)} / mois',
                        style: const TextStyle(color: C.accent, fontWeight: FontWeight.w900, fontSize: 20)),
                  ]),
                ),
                Field(hint: '🔎 Nom, ville, téléphone ou code', controller: _search, onChanged: (_) => setState(() {})),
                ...list.map((s) {
                  final ok = isSubscribed(s);
                  final d = subscriptionDate(s);
                  return CardBox(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text('${s['name']}', style: const TextStyle(fontWeight: FontWeight.w800))),
                        Badge2(ok ? 'Actif' : 'Expiré', color: ok ? C.success : C.danger),
                      ]),
                      Muted('Code ${salonCode(s)} · ${s['city'] ?? ''} · ${s['phone'] ?? ''}'),
                      Text("Jusqu'au ${d != null ? frDate(d) : '—'}"),
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        Btn('+1 mois', small: true, onPressed: () => _extend(s, 1)),
                        Btn('+3 mois', small: true, onPressed: () => _extend(s, 3)),
                        Btn('+12 mois', small: true, onPressed: () => _extend(s, 12)),
                        Btn('WhatsApp', small: true, kind: BtnKind.success, onPressed: () => openWhatsApp(s['whatsapp'] ?? s['phone'])),
                      ]),
                    ]),
                  );
                }),
              ]);
            },
          )
        else if (_tab == 'catalogue')
          const SizedBox()
        else if (!_cfgLoaded)
          const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()))
        else ...[
          const Text('Paiement des abonnements', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Field(label: 'Votre WhatsApp (admin)', controller: _f['adminWhatsapp']!, keyboard: TextInputType.phone),
          Field(label: 'Numéro Orange Money', controller: _f['payOrange']!, keyboard: TextInputType.phone),
          Field(label: 'Numéro Moov Money', controller: _f['payMoov']!, keyboard: TextInputType.phone),
          Field(label: 'Numéro Wave', controller: _f['payWave']!, keyboard: TextInputType.phone),
          const Text('Menu « Mises à jour »', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Field(label: 'Dernière version publiée (ex : 1.1.0)', controller: _f['latestVersion']!),
          Field(label: "Lien de téléchargement de l'APK", controller: _f['apkUrl']!, keyboard: TextInputType.url),
          Field(label: 'Nouveautés de la version', controller: _f['updateNotes']!, multiline: true),
          Btn('Enregistrer', onPressed: _saveCfg),
        ],
      ]),
    );
  }
}

/// Validation des modèles que les salons proposent au catalogue général.
class CatalogueModeration extends StatefulWidget {
  const CatalogueModeration({super.key});
  @override
  State<CatalogueModeration> createState() => _CatalogueModerationState();
}

class _CatalogueModerationState extends State<CatalogueModeration> {
  String _status = 'pending';

  Future<void> _set(J d, String status) async {
    String reason = '';
    if (status == 'rejected') {
      final c = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (x) => AlertDialog(
          title: const Text('Refuser ce modèle ?'),
          content: TextField(controller: c, decoration: const InputDecoration(hintText: 'Motif (ex : photo floue)')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(x, false), child: const Text('Annuler')),
            TextButton(onPressed: () => Navigator.pop(x, true), child: const Text('Refuser', style: TextStyle(color: C.danger))),
          ],
        ),
      );
      if (ok != true) return;
      reason = c.text.trim();
    }
    await sharedCol.doc(d['id']).update({
      'status': status,
      'rejectReason': reason,
      if (status == 'approved') 'approvedAt': FieldValue.serverTimestamp(),
    });
    if (mounted) toast(context, status == 'approved' ? 'Modèle publié dans le catalogue ✅' : 'Modèle refusé');
  }

  Future<void> _zoom(J d) async {
    final p = await sharedPhotos.doc(d['id']).get();
    if (mounted) zoomPhoto(context, (p.data()?['photo'] ?? d['thumb']) as String?);
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Muted('Modèles proposés par les salons. Validez-les pour que toutes les clientes les voient.'),
      const SizedBox(height: 8),
      Wrap(children: [
        SelChip('⏳ En attente', selected: _status == 'pending', onTap: () => setState(() => _status = 'pending')),
        SelChip('✅ Publiés', selected: _status == 'approved', onTap: () => setState(() => _status = 'approved')),
        SelChip('❌ Refusés', selected: _status == 'rejected', onTap: () => setState(() => _status = 'rejected')),
      ]),
      StreamBuilder<QuerySnapshot<J>>(
        key: ValueKey(_status),
        stream: sharedCol.where('status', isEqualTo: _status).snapshots(),
        builder: (c, snap) {
          if (snap.hasError) return Muted('Erreur : ${snap.error}');
          if (!snap.hasData) return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
          final list = snap.data!.docs.map(docMap).toList();
          if (list.isEmpty) return const EmptyState('Rien ici pour le moment.');
          return Column(
            children: list
                .map((d) => CardBox(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        GestureDetector(onTap: () => _zoom(d), child: PhotoBox(d['thumb'] as String?, width: 80, height: 106, radius: 10)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${d['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            Muted('${d['category']} · ${d['salonName']}${'${d['city'] ?? ''}'.isNotEmpty ? ' (${d['city']})' : ''}', size: 12),
                            if (((d['faces'] as List?) ?? []).isNotEmpty) Muted('Visages : ${(d['faces'] as List).join(', ')}', size: 12),
                            if ('${d['rejectReason'] ?? ''}'.isNotEmpty) Muted('Motif : ${d['rejectReason']}', size: 12),
                            const SizedBox(height: 6),
                            Wrap(spacing: 6, runSpacing: 6, children: [
                              if (_status != 'approved') Btn('Valider', small: true, kind: BtnKind.success, onPressed: () => _set(d, 'approved')),
                              if (_status != 'rejected') Btn('Refuser', small: true, kind: BtnKind.outline, onPressed: () => _set(d, 'rejected')),
                            ]),
                          ]),
                        ),
                      ]),
                    ))
                .toList(),
          );
        },
      ),
    ]);
  }
}
