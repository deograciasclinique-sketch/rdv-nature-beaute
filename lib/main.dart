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
    if (st.user == null) return const GuestShell(); // catalogue visible sans compte
    if (st.profile == null) return const Loading(); // compte en cours de création
    return st.isManager ? const ManagerShell() : const ClientShell();
  }
}
