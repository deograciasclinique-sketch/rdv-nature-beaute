import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';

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
  bool _guestLoading = false;

  Future<void> _guest() async {
    setState(() => _guestLoading = true);
    try {
      await context.read<AppState>().continueAsGuest();
    } catch (e) {
      if (mounted) toast(context, guestErrorText(e));
    }
    if (mounted) setState(() => _guestLoading = false);
  }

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
      body: ListView(padding: EdgeInsets.zero, children: [
        BrandHeader(
          padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 34, 24, 40),
          child: Column(children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 4),
                boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 8))],
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset('assets/icon.png', fit: BoxFit.cover),
            ),
            const SizedBox(height: 16),
            const Text(appName,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.6)),
            const SizedBox(height: 6),
            const Text("Choisissez votre coiffure, réservez,\net arrivez à l'heure au salon ✨",
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, height: 1.35)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 26),
          Btn('💇🏾‍♀️ Je suis cliente : voir les modèles et réserver', kind: BtnKind.accent, onPressed: _guest, loading: _guestLoading),
          const Center(child: Muted('Sans créer de compte.', size: 12)),
          const SizedBox(height: 22),
          const Row(children: [
            Expanded(child: Divider()),
            Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Muted('Espace salon ou compte existant', size: 12)),
            Expanded(child: Divider()),
          ]),
          const SizedBox(height: 12),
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
      ]),
    );
  }
}
