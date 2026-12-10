import 'package:flutter/material.dart';

import '../theme.dart';
import 'auth/login_screen.dart';
import 'catalogue/catalogue_screen.dart';

/// Onglet affiché quand personne n'est connecté (0 = catalogue, 1 = connexion).
final guestTab = ValueNotifier<int>(0);

/// Ouverture de l'APK sans compte : le catalogue d'abord, la connexion ensuite.
class GuestShell extends StatelessWidget {
  const GuestShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: guestTab,
      builder: (context, tab, _) => Scaffold(
        appBar: tab == 0 ? AppBar(title: const Text(appName)) : null,
        body: IndexedStack(index: tab, children: const [CatalogueScreen(), LoginScreen()]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => guestTab.value = i,
          destinations: const [
            NavigationDestination(icon: Text('📖', style: TextStyle(fontSize: 22)), label: 'Catalogue'),
            NavigationDestination(icon: Text('👤', style: TextStyle(fontSize: 22)), label: 'Se connecter'),
          ],
        ),
      ),
    );
  }
}
