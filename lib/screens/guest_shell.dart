import 'package:flutter/material.dart';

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
        body: IndexedStack(index: tab, children: const [CatalogueScreen(), LoginScreen()]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => guestTab.value = i,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'Catalogue'),
            NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Se connecter'),
          ],
        ),
      ),
    );
  }
}
