import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';
import '../admin/admin_screen.dart';
import '../common/updates_screen.dart';
import 'my_appointments.dart';
import 'salon_detail.dart';

class ClientShell extends StatefulWidget {
  const ClientShell({super.key});
  @override
  State<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends State<ClientShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    const titles = [appName, 'Mes rendez-vous', 'Mon compte'];
    return Scaffold(
      appBar: AppBar(title: Text(titles[_tab])),
      body: IndexedStack(index: _tab, children: [
        const ClientHome(),
        const MyAppointments(),
        ClientMenu(onOpenRdv: () => setState(() => _tab = 1)),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Text('💇🏾‍♀️', style: TextStyle(fontSize: 22)), label: 'Salons'),
          NavigationDestination(icon: Text('📅', style: TextStyle(fontSize: 22)), label: 'Mes RDV'),
          NavigationDestination(icon: Text('👤', style: TextStyle(fontSize: 22)), label: 'Compte'),
        ],
      ),
    );
  }
}

// ============================ ACCUEIL ============================
class ClientHome extends StatefulWidget {
  const ClientHome({super.key});
  @override
  State<ClientHome> createState() => _ClientHomeState();
}

class _ClientHomeState extends State<ClientHome> {
  List<J> _salons = [];
  J? _pos;
  bool _loading = true;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _locate();
  }

  Future<void> _load() async {
    try {
      final q = await db.collection('salons').where('subscriptionUntil', isGreaterThan: Timestamp.now()).get();
      _salons = q.docs.map(docMap).toList();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium));
      if (mounted) setState(() => _pos = {'lat': p.latitude, 'lng': p.longitude});
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final name = '${context.watch<AppState>().profile?['name'] ?? ''}'.split(' ').first;
    final s = _search.text.trim().toLowerCase();
    final list = _salons
        .map((x) => {...x, 'dist': distanceKm(_pos, x['location'] as J?)})
        .where((x) => s.isEmpty || '${x['name']} ${x['city']} ${x['address']}'.toLowerCase().contains(s))
        .toList()
      ..sort((a, b) => ((a['dist'] as double?) ?? 9999).compareTo((b['dist'] as double?) ?? 9999));
    final promos = list.where((x) => x['promoActive'] == true && '${x['promoText'] ?? ''}'.isNotEmpty).toList();

    void open(J salon) => Navigator.push(context, MaterialPageRoute(builder: (_) => SalonDetail(salonId: salon['id'])));

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Bonjour $name 👋', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: C.text)),
        const Muted("Quelle coiffure vous fait envie aujourd'hui ?"),
        const SizedBox(height: 12),
        Field(hint: '🔎  Rechercher un salon, un quartier…', controller: _search, onChanged: (_) => setState(() {})),
        if (promos.isNotEmpty) ...[
          const Text('🔥 Promotions du moment', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          SizedBox(
            height: 130,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: promos
                  .map((p) => GestureDetector(
                        onTap: () => open(p),
                        child: Container(
                          width: 260,
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(16)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${p['name']}', style: const TextStyle(color: C.accent, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 6),
                            Expanded(
                              child: Text('${p['promoText']}',
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                            ),
                            const Text('Voir le salon ›', style: TextStyle(color: Color(0xFFF3D3E6), fontSize: 12)),
                          ]),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
        ],
        Text(_pos != null ? '📍 Salons près de vous' : '💈 Salons',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        if (_loading) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
        if (!_loading && list.isEmpty) const EmptyState('Aucun salon trouvé pour le moment.'),
        ...list.map((x) => CardBox(
              padding: EdgeInsets.zero,
              onTap: () => open(x),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                PhotoBox(x['coverPhoto'] as String?, height: 140, width: double.infinity),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text('${x['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
                      if (x['dist'] != null) Badge2(distanceLabel(x['dist'] as double)),
                    ]),
                    const SizedBox(height: 2),
                    Muted([x['city'], x['address']].where((e) => e != null && '$e'.isNotEmpty).join(' · ').isEmpty
                        ? 'Adresse non renseignée'
                        : [x['city'], x['address']].where((e) => e != null && '$e'.isNotEmpty).join(' · ')),
                    if (x['promoActive'] == true && '${x['promoText'] ?? ''}'.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('🔥 ${x['promoText']}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.primary, fontWeight: FontWeight.w700)),
                      ),
                  ]),
                ),
              ]),
            )),
      ]),
    );
  }
}

// ============================ COMPTE ============================
class ClientMenu extends StatelessWidget {
  final VoidCallback onOpenRdv;
  const ClientMenu({super.key, required this.onOpenRdv});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('${st.profile?['name'] ?? ''}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
      Muted('${st.profile?['phone'] ?? ''}'),
      const SizedBox(height: 14),
      MenuTile(icon: '📅', title: 'Mes rendez-vous', onTap: onOpenRdv),
      const UpdatesMenuTile(),
      if (st.isAdmin)
        MenuTile(
          icon: '🛡️',
          title: 'Administration',
          sub: 'Salons, abonnements, versions',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminScreen())),
        ),
      MenuTile(
        icon: '🚪',
        title: 'Se déconnecter',
        color: C.danger,
        onTap: () async {
          if (await confirmDialog(context, 'Se déconnecter ?', '')) await st.logout();
        },
      ),
    ]);
  }
}
