import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../services/invite_code.dart';
import '../../services/salon_code.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';
import '../../catalogue/catalogue_data.dart';
import '../admin/admin_screen.dart';
import '../catalogue/catalogue_screen.dart';
import '../common/updates_screen.dart';
import 'my_appointments.dart';
import 'salon_detail.dart';

class ClientShell extends StatefulWidget {
  const ClientShell({super.key});
  @override
  State<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends State<ClientShell> {
  int _tab = 0; // 0 catalogue · 1 mon salon · 2 mes RDV · 3 compte

  @override
  void initState() {
    super.initState();
    // Modèle choisi dans le catalogue avant la connexion : on l'envoie maintenant.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final id = await takePendingItem();
      if (id == null || !mounted) return;
      final item = await catalogueItemById(id);
      if (item != null && mounted) await proposeToSalon(context, item);
    });
  }

  @override
  Widget build(BuildContext context) {
    final salonName = context.watch<AppState>().salon?['name'];
    final titles = ['Catalogue', '${salonName ?? appName}', 'Mes rendez-vous', 'Mon compte'];
    return Scaffold(
      appBar: _tab == 0 ? null : AppBar(title: Text(titles[_tab])),
      body: IndexedStack(index: _tab, children: [
        const CatalogueScreen(),
        const ClientHome(),
        const MyAppointments(),
        ClientMenu(onOpenRdv: () => setState(() => _tab = 2)),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'Catalogue'),
          NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Mon salon'),
          NavigationDestination(icon: Icon(Icons.event_outlined), selectedIcon: Icon(Icons.event), label: 'Mes RDV'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Compte'),
        ],
      ),
    );
  }
}

// ============================ ACCUEIL ============================
/// La cliente voit uniquement le salon dont elle a saisi le code.
class ClientHome extends StatelessWidget {
  const ClientHome({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final id = st.homeSalonId;
    if (id == null || st.salonMissing) return const JoinSalon();
    final salon = st.salon;
    if (salon == null) return const Loading();
    if (!isSubscribed(salon)) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        Text('${salon['name']}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        const EmptyState("Ce salon n'accepte pas de réservations en ligne pour le moment. Contactez-le directement."),
        Btn('📞 Appeler le salon', kind: BtnKind.outline, onPressed: () => callPhone(salon['phone'])),
        Btn('WhatsApp', kind: BtnKind.success, onPressed: () => openWhatsApp(salon['whatsapp'] ?? salon['phone'])),
      ]);
    }
    return SalonDetail(key: ValueKey(id), salonId: id, embedded: true);
  }
}

/// Saisie du code du salon (nouvelle cliente, ancien compte ou changement de salon).
class JoinSalon extends StatefulWidget {
  final bool popOnSuccess;
  const JoinSalon({super.key, this.popOnSuccess = false});
  @override
  State<JoinSalon> createState() => _JoinSalonState();
}

class _JoinSalonState extends State<JoinSalon> {
  final _code = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    findInviteCode().then((c) {
      if (c != null && mounted && _code.text.isEmpty) setState(() => _code.text = c);
    });
  }

  Future<void> _join() async {
    final st = context.read<AppState>();
    if (normalizeCode(_code.text).length != codeLength) {
      toast(context, 'Le code du salon a $codeLength caractères.');
      return;
    }
    setState(() => _loading = true);
    final nav = Navigator.of(context);
    try {
      final id = await salonIdFromCode(_code.text);
      if (id == null) {
        if (mounted) toast(context, 'Code inconnu. Vérifiez-le auprès de votre salon.');
      } else {
        await db.collection('users').doc(st.user!.uid).update({'homeSalonId': id});
        if (mounted) toast(context, 'Bienvenue dans votre salon 💇🏾‍♀️');
        if (widget.popOnSuccess) nav.pop();
      }
    } catch (e) {
      if (mounted) toast(context, 'Erreur : $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      const SizedBox(height: 20),
      const Center(child: Text('🔑', style: TextStyle(fontSize: 56))),
      const SizedBox(height: 8),
      const Center(child: TitleText('Code de votre salon')),
      const Muted('Demandez à votre salon de coiffure ou de beauté son code à 6 caractères, puis saisissez-le ici. '
          'Vous verrez ses modèles, ses prix et ses promotions, et vous pourrez réserver.'),
      const SizedBox(height: 14),
      Field(hint: 'ex : K7M2QX', controller: _code),
      Btn('Valider', onPressed: _join, loading: _loading),
    ]);
  }
}

// ============================ COMPTE ============================
class ClientMenu extends StatelessWidget {
  final VoidCallback onOpenRdv;
  const ClientMenu({super.key, required this.onOpenRdv});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final guestName = '${st.profile?['name'] ?? ''}'.trim();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(st.isGuest && guestName.isEmpty ? 'Cliente invitée' : guestName,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
      Muted(st.isGuest ? 'Sans compte · vos rendez-vous sont gardés sur ce téléphone' : '${st.profile?['phone'] ?? ''}'),
      const SizedBox(height: 14),
      MenuTile(
        icon: '💈',
        title: st.salon != null ? 'Mon salon : ${st.salon!['name']}' : 'Mon salon',
        sub: 'Changer de salon avec un autre code',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => Scaffold(appBar: AppBar(title: const Text('Changer de salon')), body: const JoinSalon(popOnSuccess: true)),
          ),
        ),
      ),
      MenuTile(icon: '📅', title: 'Mes rendez-vous', onTap: onOpenRdv),
      const UpdatesMenuTile(),
      if (st.isAdmin)
        MenuTile(
          icon: '🛡️',
          title: 'Administration',
          sub: 'Salons, abonnements, versions',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminScreen())),
        ),
      if (st.isGuest)
        MenuTile(
          icon: '💈',
          title: 'Espace salon / se connecter',
          sub: 'Pour les gérantes et les comptes existants',
          onTap: () async {
            if (await confirmDialog(context, 'Quitter le mode invitée ?',
                'Vos rendez-vous déjà pris restent enregistrés chez le salon, mais vous ne les verrez plus dans cette application.')) {
              await st.logout();
            }
          },
        )
      else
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
