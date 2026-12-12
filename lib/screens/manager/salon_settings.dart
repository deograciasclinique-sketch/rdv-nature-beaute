import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

class SalonSettings extends StatefulWidget {
  const SalonSettings({super.key});
  @override
  State<SalonSettings> createState() => _SalonSettingsState();
}

class _SalonSettingsState extends State<SalonSettings> {
  late final J s = context.read<AppState>().salon!;
  late final _name = TextEditingController(text: '${s['name'] ?? ''}');
  late final _desc = TextEditingController(text: '${s['description'] ?? ''}');
  late final _city = TextEditingController(text: '${s['city'] ?? ''}');
  late final _address = TextEditingController(text: '${s['address'] ?? ''}');
  late final _phone = TextEditingController(text: '${s['phone'] ?? ''}');
  late final _wa = TextEditingController(text: '${s['whatsapp'] ?? ''}');
  late final _open = TextEditingController(text: '${s['openTime'] ?? '08:00'}');
  late final _close = TextEditingController(text: '${s['closeTime'] ?? '20:00'}');
  late final _chairs = TextEditingController(text: '${numOf(s['chairs'] ?? 1).round()}');
  late final _stylists = TextEditingController(text: ((s['stylists'] as List?) ?? []).join(', '));
  late String? _cover = s['coverPhoto'];
  late List<int> _closed = ((s['closedDays'] as List?) ?? []).map((e) => (e as num).toInt()).toList();
  late J? _location = s['location'] is Map ? Map<String, dynamic>.from(s['location']) : null;
  bool _gps = false;
  bool _saving = false;

  Future<void> _getGps() async {
    setState(() => _gps = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw 'Activez la localisation (GPS) du téléphone.';
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        throw 'Autorisez la localisation dans les paramètres.';
      }
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
      setState(() => _location = {'lat': p.latitude, 'lng': p.longitude});
      if (mounted) toast(context, 'Position enregistrée 📍 (± ${p.accuracy.round()} m). Appuyez sur « Enregistrer ».');
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
    if (mounted) setState(() => _gps = false);
  }

  bool _validTime(String t) => RegExp(r'^\d{2}:\d{2}$').hasMatch(t.trim());

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) { toast(context, 'Le nom du salon est obligatoire.'); return; }
    if (!_validTime(_open.text) || !_validTime(_close.text)) { toast(context, 'Horaires : format attendu 08:00'); return; }
    setState(() => _saving = true);
    try {
      await db.collection('salons').doc(s['id']).update({
        'name': _name.text.trim(),
        'description': _desc.text.trim(),
        'city': _city.text.trim(),
        'address': _address.text.trim(),
        'phone': digits(_phone.text),
        'whatsapp': digits(_wa.text),
        'openTime': _open.text.trim(),
        'closeTime': _close.text.trim(),
        'chairs': digitsInt(_chairs.text) < 1 ? 1 : digitsInt(_chairs.text),
        'coverPhoto': _cover,
        'closedDays': _closed,
        'location': _location,
        'stylists': _stylists.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
      });
      if (!mounted) return;
      toast(context, 'Enregistré ✅');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) toast(context, 'Erreur : $e');
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final loc = _location;
    return Scaffold(
      appBar: AppBar(title: const Text('Mon salon')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        GestureDetector(
          onTap: () async {
            final p = await askPhoto(context);
            if (p != null) setState(() => _cover = p);
          },
          child: Column(children: [
            PhotoBox(_cover, height: 170, width: double.infinity, radius: 16),
            const SizedBox(height: 8),
            const Text('📷 Photo de couverture du salon', style: TextStyle(color: C.primary, fontWeight: FontWeight.w800)),
          ]),
        ),
        const SizedBox(height: 12),
        Field(label: 'Nom du salon', controller: _name),
        Field(label: 'Présentation (attire les clientes !)', hint: "Spécialités, ambiance, années d'expérience…", controller: _desc, multiline: true),
        Row(children: [
          Expanded(child: Field(label: 'Ville', controller: _city)),
          const SizedBox(width: 10),
          Expanded(child: Field(label: 'Quartier / repère', controller: _address)),
        ]),
        Row(children: [
          Expanded(child: Field(label: 'Téléphone', controller: _phone, keyboard: TextInputType.phone)),
          const SizedBox(width: 10),
          Expanded(child: Field(label: 'WhatsApp', controller: _wa, keyboard: TextInputType.phone)),
        ]),
        CardBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('📍 Position GPS du salon', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Muted("Placez-vous À L'INTÉRIEUR du salon puis appuyez sur le bouton. Les clientes pourront ouvrir l'itinéraire jusqu'à vous.",
                size: 12),
            const SizedBox(height: 6),
            Text(
              loc != null
                  ? '✔ Enregistrée (${numOf(loc['lat']).toStringAsFixed(5)}, ${numOf(loc['lng']).toStringAsFixed(5)})'
                  : 'Pas encore enregistrée',
              style: TextStyle(color: loc != null ? C.success : C.danger),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Btn('Capturer ma position', small: true, loading: _gps, onPressed: _getGps),
              if (loc != null) Btn('Vérifier sur la carte', small: true, kind: BtnKind.outline, onPressed: () => openUrl(mapsLink(loc)!)),
            ]),
          ]),
        ),
        const Label('Horaires'),
        Row(children: [
          Expanded(child: Field(hint: '08:00', controller: _open, keyboard: TextInputType.datetime)),
          const Padding(padding: EdgeInsets.fromLTRB(10, 0, 10, 12), child: Text('à')),
          Expanded(child: Field(hint: '20:00', controller: _close, keyboard: TextInputType.datetime)),
        ]),
        const Label('Jours de fermeture'),
        Wrap(
          children: List.generate(7, (i) {
            final on = _closed.contains(i);
            return SelChip(joursCourts[i], selected: on, onTap: () => setState(() {
                if (on) {
                  _closed.remove(i);
                } else {
                  _closed.add(i);
                }
              }));
          }),
        ),
        const SizedBox(height: 6),
        Field(label: 'Nombre de coiffeuses / postes (clientes servies en même temps)', controller: _chairs, keyboard: TextInputType.number),
        Field(label: 'Prénoms des coiffeuses (séparés par des virgules)', hint: 'ex : Awa, Mariam, Fatou', controller: _stylists),
        const Muted('Les clientes pourront choisir leur coiffeuse, et vous verrez le planning de chacune dans « Rendez-vous ».', size: 12),
        const SizedBox(height: 8),
        Btn('Enregistrer', onPressed: _save, loading: _saving),
      ]),
    );
  }
}
