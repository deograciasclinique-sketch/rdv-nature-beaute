import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../catalogue/catalogue_data.dart';
import '../../catalogue/face_analyzer.dart';
import '../../catalogue/face_shapes.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/ui.dart';

/// Dessin simple de chaque forme de visage.
class FaceShapeIcon extends StatelessWidget {
  final String shapeId;
  final double size;
  final bool selected;
  const FaceShapeIcon(this.shapeId, {super.key, this.size = 56, this.selected = false});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size * 0.8, size), painter: _FacePainter(shapeId, selected ? C.primary : C.muted));
}

class _FacePainter extends CustomPainter {
  final String id;
  final Color color;
  _FacePainter(this.id, this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final p = Path();
    switch (id) {
      case 'rond':
        p.addOval(Rect.fromCenter(center: Offset(w / 2, h / 2), width: w * 0.95, height: w * 0.95));
      case 'carre':
        p.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.05, h * 0.12, w * 0.9, h * 0.8), Radius.circular(w * 0.18)));
      case 'long':
        p.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.17, 0, w * 0.66, h), Radius.circular(w * 0.3)));
      case 'coeur':
        p
          ..moveTo(w * 0.05, h * 0.2)
          ..quadraticBezierTo(w * 0.5, -h * 0.05, w * 0.95, h * 0.2)
          ..quadraticBezierTo(w * 0.95, h * 0.55, w * 0.5, h * 0.98)
          ..quadraticBezierTo(w * 0.05, h * 0.55, w * 0.05, h * 0.2);
      case 'losange':
        p
          ..moveTo(w * 0.5, 0)
          ..quadraticBezierTo(w * 0.75, h * 0.12, w * 0.98, h * 0.45)
          ..quadraticBezierTo(w * 0.75, h * 0.8, w * 0.5, h)
          ..quadraticBezierTo(w * 0.25, h * 0.8, w * 0.02, h * 0.45)
          ..quadraticBezierTo(w * 0.25, h * 0.12, w * 0.5, 0);
      default: // ovale
        p.addOval(Rect.fromLTWH(w * 0.05, 0, w * 0.9, h));
    }
    canvas.drawPath(p, Paint()..color = color.withValues(alpha: 0.15));
    canvas.drawPath(
        p,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.id != id || old.color != color;
}

/// Écran « Ma forme de visage » : selfie analysé (Android) ou choix à la main.
/// Renvoie l'identifiant choisi (Navigator.pop) et l'enregistre sur le téléphone.
class FaceShapeScreen extends StatefulWidget {
  final String? current;
  const FaceShapeScreen({super.key, this.current});
  @override
  State<FaceShapeScreen> createState() => _FaceShapeScreenState();
}

class _FaceShapeScreenState extends State<FaceShapeScreen> {
  bool _analyzing = false;

  Future<void> _choose(String id) async {
    await setFaceShape(id);
    if (mounted) Navigator.pop(context, id);
  }

  Future<void> _selfie() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 1080,
      imageQuality: 90,
    );
    if (x == null) return;
    setState(() => _analyzing = true);
    final r = await analyzeFacePhoto(x.path);
    if (!mounted) return;
    setState(() => _analyzing = false);
    final shape = faceShapeById(r.shapeId);
    if (shape == null) {
      toast(context, r.error ?? 'Analyse impossible, choisissez votre forme ci-dessous.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Visage plutôt ${shape.label.toLowerCase()}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          FaceShapeIcon(shape.id, size: 80, selected: true),
          const SizedBox(height: 12),
          Text(shape.howTo, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          const Muted("C'est une estimation. Si ça ne vous ressemble pas, choisissez vous-même.", size: 12),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Choisir moi-même')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text("Oui, c'est moi", style: TextStyle(fontWeight: FontWeight.w800))),
        ],
      ),
    );
    if (ok == true) await _choose(shape.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ma forme de visage')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (faceAnalysisSupported) ...[
          CardBox(
            color: C.primary,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('🤳 Trouver ma forme avec un selfie',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
              const SizedBox(height: 6),
              const Text(
                'Tenez le téléphone droit, visage bien en face, cheveux dégagés et bonne lumière. '
                "La photo est analysée sur votre téléphone : elle n'est envoyée nulle part.",
                style: TextStyle(color: Colors.white70, height: 1.35),
              ),
              const SizedBox(height: 10),
              Btn('Prendre mon selfie', kind: BtnKind.accent, loading: _analyzing, onPressed: _selfie),
            ]),
          ),
          const SizedBox(height: 4),
          const Center(child: Muted('— ou choisissez vous-même —')),
          const SizedBox(height: 10),
        ] else
          const Muted('Regardez-vous dans un miroir, cheveux attachés, et choisissez la forme qui ressemble le plus à votre visage.'),
        ...faceShapes.map((f) {
          final on = widget.current == f.id;
          return CardBox(
            color: on ? C.pink : Colors.white,
            onTap: () => _choose(f.id),
            child: Row(children: [
              FaceShapeIcon(f.id, selected: on),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(f.label + (on ? '  ✓' : ''), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  const SizedBox(height: 2),
                  Muted(f.howTo, size: 13),
                ]),
              ),
            ]),
          );
        }),
        if (widget.current != null)
          TextButton(
            onPressed: () async {
              await setFaceShape(null);
              if (context.mounted) Navigator.pop(context, '');
            },
            child: const Text('Ne plus trier selon mon visage', style: TextStyle(color: C.muted)),
          ),
      ]),
    );
  }
}

/// Conseils pour une forme de visage.
class FaceTipsCard extends StatelessWidget {
  final FaceShape shape;
  const FaceTipsCard(this.shape, {super.key});
  @override
  Widget build(BuildContext context) {
    return CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          FaceShapeIcon(shape.id, size: 40, selected: true),
          const SizedBox(width: 10),
          Expanded(child: Text('Conseils visage ${shape.label.toLowerCase()}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
        ]),
        const SizedBox(height: 8),
        ...shape.hairYes.map((t) => Text('✅ $t', style: const TextStyle(height: 1.4))),
        ...shape.hairNo.map((t) => Text('🚫 $t', style: const TextStyle(height: 1.4, color: C.muted))),
        const SizedBox(height: 6),
        Text('💄 ${shape.makeup}', style: const TextStyle(height: 1.4)),
      ]),
    );
  }
}
