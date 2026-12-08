import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  String _role = 'client';
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _salonName = TextEditingController();
  final _city = TextEditingController();
  bool _loading = false;

  Future<void> _register() async {
    final d = digits(_phone.text);
    if (_name.text.trim().isEmpty || d.length < 8) { toast(context, 'Entrez votre nom et un numéro valide.'); return; }
    if (_pass.text.length < 6) { toast(context, 'Le mot de passe doit avoir au moins 6 caractères.'); return; }
    if (_role == 'manager' && _salonName.text.trim().isEmpty) { toast(context, 'Entrez le nom de votre salon.'); return; }
    setState(() => _loading = true);
    final nav = Navigator.of(context);
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: phoneToEmail(d), password: _pass.text);
      final uid = cred.user!.uid;
      String? salonId;
      if (_role == 'manager') {
        final ref = db.collection('salons').doc();
        salonId = ref.id;
        await ref.set({
          'name': _salonName.text.trim(),
          'city': _city.text.trim(),
          'address': '',
          'phone': d,
          'whatsapp': d,
          'description': '',
          'coverPhoto': null,
          'location': null,
          'openTime': '08:00',
          'closeTime': '20:00',
          'closedDays': [0],
          'chairs': 2,
          'promoText': '',
          'promoActive': false,
          'ownerId': uid,
          'subscriptionUntil': Timestamp.fromDate(DateTime.now().add(const Duration(days: trialDays))),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await db.collection('users').doc(uid).set({
        'name': _name.text.trim(),
        'phone': d,
        'role': _role,
        'salonId': salonId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      nav.popUntil((r) => r.isFirst);
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        toast(context, e.code == 'email-already-in-use' ? 'Ce numéro a déjà un compte. Connectez-vous.' : 'Erreur : ${e.message}');
      }
    } catch (e) {
      if (mounted) toast(context, 'Erreur : $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Widget _roleCard(String value, String icon, String title, String sub) {
    final on = _role == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _role = value),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: on ? C.pink : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? C.primary : C.border, width: 2),
          ),
          child: Column(children: [
            Text(icon, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 6),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: C.text)),
            Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 11)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inscription')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const TitleText('Créer un compte'),
        const Muted('Vous êtes…'),
        const SizedBox(height: 10),
        Row(children: [
          _roleCard('client', '👩🏾', 'Cliente', 'Je réserve ma coiffure'),
          _roleCard('manager', '💈', 'Salon', "J'inscris mon salon\n$trialDays jours gratuits"),
        ]),
        const SizedBox(height: 18),
        Field(label: 'Votre nom', hint: 'Nom et prénom', controller: _name),
        Field(label: 'Numéro de téléphone', hint: 'ex : 70 00 00 00', controller: _phone, keyboard: TextInputType.phone),
        Field(label: 'Mot de passe', hint: '6 caractères minimum', controller: _pass, obscure: true),
        if (_role == 'manager') ...[
          Field(label: 'Nom du salon', hint: 'ex : Salon Belle Afrique', controller: _salonName),
          Field(label: 'Ville / quartier', hint: "ex : Ouagadougou, Patte d'Oie", controller: _city),
        ],
        Btn('Créer mon compte', onPressed: _register, loading: _loading),
      ]),
    );
  }
}
