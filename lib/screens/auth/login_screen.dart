import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';
import 'register_screen.dart';

String phoneToEmail(String phone) => '${digits(phone)}$phoneDomain';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;

  Future<void> _login() async {
    if (digits(_phone.text).length < 8 || _pass.text.isEmpty) {
      toast(context, 'Entrez votre numéro et votre mot de passe.');
      return;
    }
    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: phoneToEmail(_phone.text), password: _pass.text);
    } catch (_) {
      if (mounted) toast(context, 'Numéro ou mot de passe incorrect.');
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 50, 20, 30), children: [
          Center(
            child: Container(
              width: 110,
              height: 110,
              decoration: const BoxDecoration(color: C.primary, shape: BoxShape.circle),
              clipBehavior: Clip.antiAlias,
              child: Image.asset('assets/icon.png', fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 14),
          const Text(appName,
              textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: C.primary)),
          const SizedBox(height: 4),
          const Text("Choisissez votre coiffure, réservez,\net arrivez à l'heure au salon ✨",
              textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
          const SizedBox(height: 30),
          Field(label: 'Numéro de téléphone', hint: 'ex : 70 00 00 00', controller: _phone, keyboard: TextInputType.phone),
          Field(label: 'Mot de passe', hint: '••••••', controller: _pass, obscure: true),
          Btn('Se connecter', onPressed: _login, loading: _loading),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
            child: const Text.rich(TextSpan(children: [
              TextSpan(text: 'Pas encore de compte ? ', style: TextStyle(color: C.muted)),
              TextSpan(text: 'Créer un compte', style: TextStyle(color: C.primary, fontWeight: FontWeight.w800)),
            ])),
          ),
        ]),
      ),
    );
  }
}
