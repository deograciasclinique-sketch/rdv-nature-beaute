import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';
import 'poster_screen.dart';

const _idees = [
  '-20 % sur toutes les tresses ce week-end !',
  'Mèches offertes pour toute pose de tissage cette semaine',
  'Vendredi : manucure offerte pour toute coiffure à partir de 10 000 F',
  'Venez à 2 copines, la 2e paie moitié prix !',
  'Spécial fête : réservez tôt, places limitées 🎉',
];

class PromotionScreen extends StatefulWidget {
  const PromotionScreen({super.key});
  @override
  State<PromotionScreen> createState() => _PromotionScreenState();
}

class _PromotionScreenState extends State<PromotionScreen> {
  late final J s = context.read<AppState>().salon!;
  late final _text = TextEditingController(text: '${s['promoText'] ?? ''}');
  late bool _active = s['promoActive'] == true;
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final on = _active && _text.text.trim().isNotEmpty;
    await db.collection('salons').doc(s['id']).update({'promoText': _text.text.trim(), 'promoActive': on});
    if (!mounted) return;
    setState(() => _saving = false);
    toast(context, on ? 'Promotion enregistrée ✅ Elle s’affiche en haut de l’accueil des clientes.' : 'Promotion désactivée.');
  }

  void _share() {
    final link = mapsLink(s['location']);
    final adr = [s['city'], s['address']].where((e) => e != null && '$e'.isNotEmpty).join(', ');
    Share.share('✨ ${s['name']} ✨\n'
        '${_active && _text.text.trim().isNotEmpty ? '🔥 ${_text.text.trim()}\n\n' : '\n'}'
        '${'${s['description'] ?? ''}'.isNotEmpty ? '${s['description']}\n' : ''}'
        '📍 $adr\n'
        '${link != null ? '🗺️ Itinéraire : $link\n' : ''}'
        '📞 ${s['phone']}\n\n'
        "👉 Choisissez votre modèle et réservez sur l'application $appName :\n"
        '${salonLink('${s['code'] ?? ''}')}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Promotion')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const TitleText('Promotion & publicité'),
        const Muted("Votre promotion apparaît en haut de l'application chez toutes les clientes."),
        const SizedBox(height: 12),
        Field(label: 'Texte de la promotion', hint: 'ex : -20 % sur les tresses ce week-end', controller: _text, multiline: true),
        const Text('💡 Idées', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        ..._idees.map((i) => CardBox(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              onTap: () => setState(() => _text.text = i),
              child: Text(i),
            )),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: C.primary,
          title: const Text('Promotion active', style: TextStyle(fontWeight: FontWeight.w700)),
          value: _active,
          onChanged: (v) => setState(() => _active = v),
        ),
        Btn('Enregistrer la promotion', onPressed: _save, loading: _saving),
        const SizedBox(height: 14),
        CardBox(
          color: C.pink,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('📣 Faites connaître votre salon', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Muted('Partagez la fiche de votre salon (avec itinéraire GPS) dans vos statuts WhatsApp, groupes Facebook, etc.'),
            const SizedBox(height: 6),
            Btn('Partager mon salon', kind: BtnKind.accent, onPressed: _share),
            const SizedBox(height: 10),
            Btn('🖨️ Affiche avec QR code à imprimer', kind: BtnKind.outline,
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PosterScreen(salon: s)))),
            const SizedBox(height: 6),
            const Center(child: Muted('Le QR renvoie vos clientes directement sur votre salon.', size: 11.5)),
          ]),
        ),
      ]),
    );
  }
}
