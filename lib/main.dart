import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/client/client_shell.dart';
import 'screens/guest_shell.dart';
import 'screens/manager/manager_shell.dart';
import 'services/app_state.dart';
import 'services/notif_service.dart';
import 'theme.dart';
import 'widgets/ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotifService.instance.init();
  runApp(ChangeNotifierProvider(create: (_) => AppState(), child: const RdvApp()));
}

class RdvApp extends StatelessWidget {
  const RdvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const Root(),
    );
  }
}

class Root extends StatelessWidget {
  const Root({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    if (!st.authLoaded) return const Loading();
    // Lien d'un salon (…/?code=XXXXXX) : la cliente entre directement, sans compte.
    if (st.user == null) return st.pendingSalonCode != null ? const GuestStart() : const GuestShell(); // catalogue visible sans compte
    if (st.profile == null) return const Loading(); // compte en cours de création
    return st.isManager ? const ManagerShell() : const ClientShell();
  }
}

/// Arrivée par le lien d'un salon : connexion invitée automatique.
class GuestStart extends StatefulWidget {
  const GuestStart({super.key});
  @override
  State<GuestStart> createState() => _GuestStartState();
}

class _GuestStartState extends State<GuestStart> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    try {
      await context.read<AppState>().continueAsGuest();
    } catch (e) {
      if (mounted) setState(() => _error = guestErrorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error == null) return const Loading();
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 40),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Btn('Réessayer', onPressed: () { setState(() => _error = null); _go(); }),
          TextButton(
            onPressed: () => context.read<AppState>().clearPendingCode(),
            child: const Text('Se connecter avec un compte'),
          ),
        ]),
      ),
    );
  }
}
