import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../catalogue/catalogue_data.dart';
import '../../catalogue/face_analyzer.dart';
import '../../catalogue/makeup_engine.dart';
import '../../services/app_state.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';
import 'catalogue_screen.dart' show proposeToSalon;

/// Essayage virtuel du maquillage sur la photo de la cliente.
/// Tout se fait sur le téléphone (Google ML Kit) : la photo n'est envoyée nulle part.
class MakeupTryOnScreen extends StatefulWidget {
  const MakeupTryOnScreen({super.key});
  @override
  State<MakeupTryOnScreen> createState() => _MakeupTryOnScreenState();
}

class _MakeupTryOnScreenState extends State<MakeupTryOnScreen> {
  MakeupFace? _face;
  ui.Image? _image;
  final _look = MakeupLook();
  int _version = 0;
  bool _loading = false;
  bool _before = false;
  bool _busy = false;
  String _zone = 'lips';

  Future<void> _pick(ImageSource src) async {
    final x = await ImagePicker().pickImage(source: src, preferredCameraDevice: CameraDevice.front, maxWidth: 1600, imageQuality: 92);
    if (x == null) return;
    setState(() => _loading = true);
    final f = await detectMakeupFace(x.path);
    if (!mounted) return;
    if (f == null) {
      setState(() => _loading = false);
      toast(context, 'Visage non trouvé. Prenez la photo bien en face, avec une bonne lumière, visage dégagé.');
      return;
    }
    final codec = await ui.instantiateImageCodec(f.bytes);
    final frame = await codec.getNextFrame();
    if (!mounted) return;
    setState(() {
      _face = f;
      _image = frame.image;
      _loading = false;
      if (_look.isEmpty) _look.lips = lipShades.first.color; // un premier aperçu tout de suite
      _version++;
    });
  }

  Future<String?> _resultDataUri() async {
    final png = await renderLook(_image!, _face!, _look, maxW: 720);
    final decoded = img.decodePng(png);
    if (decoded == null) return null;
    return 'data:image/jpeg;base64,${base64Encode(img.encodeJpg(decoded, quality: 75))}';
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final png = await renderLook(_image!, _face!, _look, maxW: 1080);
      await Share.shareXFiles([XFile.fromData(png, mimeType: 'image/png', name: 'mon_look.png')], text: 'Mon look essayé sur $appName ✨');
    } catch (e) {
      if (mounted) toast(context, 'Erreur : $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _propose() async {
    final st = context.read<AppState>();
    if (st.user == null) {
      toast(context, 'Connectez-vous ou créez votre compte pour envoyer ce look à votre salon.');
      return;
    }
    setState(() => _busy = true);
    final uri = await _resultDataUri();
    if (!mounted) return;
    setState(() => _busy = false);
    if (uri == null) return;
    await proposeToSalon(
      context,
      CatalogueItem(id: 'look', name: 'Look maquillage essayé', category: 'Maquillage', photo: uri),
    );
  }

  Widget _swatch(Color? c, bool on, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.only(right: 10),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c ?? Colors.white,
            border: Border.all(color: on ? C.primary : C.border, width: on ? 3 : 1.5),
          ),
          child: c == null ? const Icon(Icons.block, size: 20, color: C.muted) : null,
        ),
      );

  Widget _zonePanel() {
    final (shades, cur, setC, k, setK) = switch (_zone) {
      'blush' => (blushShades, _look.blush, (Color? c) => _look.blush = c, _look.blushK, (double v) => _look.blushK = v),
      'shadow' => (shadowShades, _look.shadow, (Color? c) => _look.shadow = c, _look.shadowK, (double v) => _look.shadowK = v),
      'brows' => (browShades, _look.brows, (Color? c) => _look.brows = c, _look.browsK, (double v) => _look.browsK = v),
      _ => (lipShades, _look.lips, (Color? c) => _look.lips = c, _look.lipsK, (double v) => _look.lipsK = v),
    };
    String? currentName;
    for (final s in shades) {
      if (s.color == cur) currentName = s.name;
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: 48,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          _swatch(null, cur == null, () => setState(() { setC(null); _version++; })),
          ...shades.map((s) => _swatch(s.color, s.color == cur, () => setState(() { setC(s.color); _version++; }))),
        ]),
      ),
      Muted(currentName ?? 'Aucun', size: 12),
      if (cur != null)
        Row(children: [
          const Text('Intensité'),
          Expanded(
            child: Slider(
              value: k,
              min: 0.15,
              max: 1,
              activeColor: C.primary,
              onChanged: (v) => setState(() { setK(v); _version++; }),
            ),
          ),
        ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final f = _face, im = _image;
    return Scaffold(
      appBar: AppBar(title: const Text('💄 Essayer un maquillage')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (!faceAnalysisSupported)
          const CardBox(child: Muted("L'essayage virtuel est disponible dans l'application Android. "
              'Sur iPhone, choisissez votre modèle dans le catalogue et proposez-le à votre salon.'))
        else ...[
          if (f == null || im == null) ...[
            const Text('Voyez le maquillage sur votre propre visage ✨', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Muted("Prenez un selfie bien en face, avec une bonne lumière, sans lunettes. "
                "La photo reste sur votre téléphone : elle n'est envoyée nulle part."),
            const SizedBox(height: 14),
            Btn('🤳 Prendre un selfie', loading: _loading, onPressed: () => _pick(ImageSource.camera)),
            Btn('🖼️ Choisir une photo', kind: BtnKind.outline, onPressed: _loading ? null : () => _pick(ImageSource.gallery)),
          ] else ...[
            GestureDetector(
              onLongPressStart: (_) => setState(() => _before = true),
              onLongPressEnd: (_) => setState(() => _before = false),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: FittedBox(
                  child: SizedBox(
                    width: f.width.toDouble(),
                    height: f.height.toDouble(),
                    child: CustomPaint(painter: MakeupPainter(im, f, _look, showMakeup: !_before, version: _version)),
                  ),
                ),
              ),
            ),
            Center(child: Muted(_before ? 'Avant' : 'Appuyez longuement sur la photo pour voir « avant »', size: 12)),
            const SizedBox(height: 10),
            Wrap(children: [
              SelChip('💋 Lèvres', selected: _zone == 'lips', onTap: () => setState(() => _zone = 'lips')),
              SelChip('🌸 Blush', selected: _zone == 'blush', onTap: () => setState(() => _zone = 'blush')),
              SelChip('👁️ Fard', selected: _zone == 'shadow', onTap: () => setState(() => _zone = 'shadow')),
              SelChip('〰️ Sourcils', selected: _zone == 'brows', onTap: () => setState(() => _zone = 'brows')),
            ]),
            const SizedBox(height: 6),
            CardBox(child: _zonePanel()),
            Btn('💈 Proposer ce look à mon salon', loading: _busy, onPressed: _propose),
            Row(children: [
              Expanded(child: Btn('↗ Partager', small: true, kind: BtnKind.outline, onPressed: _busy ? null : _share)),
              const SizedBox(width: 8),
              Expanded(
                child: Btn('🔄 Autre photo', small: true, kind: BtnKind.outline, onPressed: () => setState(() { _face = null; _image = null; })),
              ),
            ]),
            const Center(child: Muted('Rendu indicatif : le résultat réel dépend des produits et du maquilleur.', size: 11)),
          ],
        ],
      ]),
    );
  }
}
