import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';
import '../admin/admin_screen.dart';
import '../common/updates_screen.dart';
import 'appointments_screen.dart';
import 'dashboard.dart';
import 'expenses_screen.dart';
import 'models_screen.dart';
import 'products_screen.dart';
import 'promotion_screen.dart';
import 'sales_screen.dart';
import 'salon_settings.dart';
import 'subscription_screen.dart';

class ManagerShell extends StatefulWidget {
  const ManagerShell({super.key});
  @override
  State<ManagerShell> createState() => _ManagerShellState();
}

class _ManagerShellState extends State<ManagerShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final salon = context.watch<AppState>().salon;
    if (salon == null) return const Loading();
    const titles = ['Tableau de bord', 'Rendez-vous', 'Mes modèles', 'Caisse – nouvelle vente', 'Menu'];
    return Scaffold(
      appBar: AppBar(title: Text(titles[_tab])),
      body: IndexedStack(index: _tab, children: [
        Dashboard(onTab: (i) => setState(() => _tab = i)),
        const AppointmentsScreen(),
        const ModelsScreen(),
        const SalesScreen(),
        const ManagerMenu(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Text('📊', style: TextStyle(fontSize: 22)), label: 'Bilan'),
          NavigationDestination(icon: Text('📅', style: TextStyle(fontSize: 22)), label: 'RDV'),
          NavigationDestination(icon: Text('💇🏾‍♀️', style: TextStyle(fontSize: 22)), label: 'Modèles'),
          NavigationDestination(icon: Text('💰', style: TextStyle(fontSize: 22)), label: 'Caisse'),
          NavigationDestination(icon: Text('☰', style: TextStyle(fontSize: 22)), label: 'Menu'),
        ],
      ),
    );
  }
}

void push(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

class ManagerMenu extends StatelessWidget {
  const ManagerMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final salon = st.salon!;
    final ok = isSubscribed(salon);
    final until = subscriptionDate(salon);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('${st.profile?['name'] ?? ''}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
      Muted('${salon['name']}'),
      const SizedBox(height: 14),
      MenuTile(icon: '🛍️', title: 'Produits & stock', sub: "Mèches, perruques, crèmes… prix d'achat / vente", onTap: () => push(context, const ProductsScreen())),
      MenuTile(icon: '💸', title: 'Dépenses', sub: 'Loyer, électricité, salaires…', onTap: () => push(context, const ExpensesScreen())),
      MenuTile(icon: '🏠', title: 'Mon salon', sub: 'Photo, présentation, horaires, position GPS', onTap: () => push(context, const SalonSettings())),
      MenuTile(icon: '📣', title: 'Promotion & publicité', sub: 'Promo affichée aux clientes, partage WhatsApp', onTap: () => push(context, const PromotionScreen())),
      MenuTile(
        icon: '⭐',
        title: 'Abonnement',
        sub: ok ? "Actif jusqu'au ${frDate(until!)}" : 'Expiré – touchez pour renouveler',
        color: ok ? null : C.danger,
        onTap: () => push(context, const SubscriptionScreen()),
      ),
      const UpdatesMenuTile(),
      if (st.isAdmin) MenuTile(icon: '🛡️', title: 'Administration', sub: 'Salons, abonnements, versions', onTap: () => push(context, const AdminScreen())),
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
