import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Points du visage utiles au maquillage (en pixels de la photo).
class MakeupFace {
  final Uint8List bytes; // photo redressée (JPEG)
  final int width, height;
  final List<Offset> face, upperLipTop, upperLipBottom, lowerLipTop, lowerLipBottom;
  final List<Offset> leftEye, rightEye, leftBrowTop, leftBrowBottom, rightBrowTop, rightBrowBottom;
  final Offset? leftCheek, rightCheek;
  const MakeupFace({
    required this.bytes,
    required this.width,
    required this.height,
    required this.face,
    required this.upperLipTop,
    required this.upperLipBottom,
    required this.lowerLipTop,
    required this.lowerLipBottom,
    required this.leftEye,
    required this.rightEye,
    required this.leftBrowTop,
    required this.leftBrowBottom,
    required this.rightBrowTop,
    required this.rightBrowBottom,
    this.leftCheek,
    this.rightCheek,
  });

  double get faceWidth {
    if (face.isEmpty) return width * 0.5;
    final xs = face.map((p) => p.dx);
    return xs.reduce(math.max) - xs.reduce(math.min);
  }
}

/// Une couleur du nuancier.
class Shade {
  final String name;
  final Color color;
  const Shade(this.name, this.color);
}

const lipShades = [
  Shade('Rouge classique', Color(0xFFB3122E)),
  Shade('Bordeaux', Color(0xFF6D1A2B)),
  Shade('Prune', Color(0xFF5B2245)),
  Shade('Chocolat', Color(0xFF4A2A22)),
  Shade('Nude caramel', Color(0xFFA86B4F)),
  Shade('Rose', Color(0xFFC2546F)),
  Shade('Corail', Color(0xFFE0604A)),
  Shade('Fuchsia', Color(0xFFC0137A)),
];
const blushShades = [
  Shade('Pêche', Color(0xFFF08A5D)),
  Shade('Rose', Color(0xFFE36A88)),
  Shade('Terracotta', Color(0xFFB8553A)),
  Shade('Prune', Color(0xFF8E3A59)),
];
const shadowShades = [
  Shade('Bronze', Color(0xFF8C5A2B)),
  Shade('Or', Color(0xFFC9A04A)),
  Shade('Prune', Color(0xFF6B2E5B)),
  Shade('Bleu nuit', Color(0xFF1F2E5A)),
  Shade('Émeraude', Color(0xFF1E6B52)),
  Shade('Noir fumé', Color(0xFF2A2326)),
];
const browShades = [
  Shade('Noir', Color(0xFF1C1414)),
  Shade('Brun foncé', Color(0xFF3B2418)),
  Shade('Brun', Color(0xFF5A3A26)),
];

/// Le maquillage choisi : une couleur (ou rien) et une intensité (0 à 1) par zone.
class MakeupLook {
  Color? lips, blush, shadow, brows;
  double lipsK = 0.7, blushK = 0.5, shadowK = 0.6, browsK = 0.6;
  bool get isEmpty => lips == null && blush == null && shadow == null && brows == null;
}

/// Dessine la photo puis le maquillage par-dessus.
class MakeupPainter extends CustomPainter {
  final ui.Image image;
  final MakeupFace f;
  final MakeupLook look;
  final bool showMakeup;
  final int version; // change à chaque modification du look (pour redessiner)
  MakeupPainter(this.image, this.f, this.look, {this.showMakeup = true, this.version = 0});

  @override
  void paint(Canvas canvas, Size size) {
    final dst = Rect.fromLTWH(0, 0, f.width.toDouble(), f.height.toDouble());
    canvas.drawImageRect(image, Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()), dst, Paint()..filterQuality = FilterQuality.high);
    if (!showMakeup) return;
    final s = f.faceWidth * 0.01; // unité de flou, proportionnelle au visage

    // Fard à paupières
    if (look.shadow != null) {
      for (final side in [(f.leftEye, f.leftBrowBottom), (f.rightEye, f.rightBrowBottom)]) {
        final p = _shadowPath(side.$1, side.$2);
        if (p != null) _apply(canvas, p, look.shadow!, look.shadowK, blur: s * 1.6);
      }
    }
    // Sourcils
    if (look.brows != null) {
      for (final side in [(f.leftBrowTop, f.leftBrowBottom), (f.rightBrowTop, f.rightBrowBottom)]) {
        if (side.$1.length < 3 || side.$2.length < 3) continue;
        final pts = [..._byX(side.$1), ..._byX(side.$2).reversed];
        _apply(canvas, _poly(pts), look.brows!, look.browsK, blur: s * 0.5, tint: 0.15);
      }
    }
    // Blush
    if (look.blush != null) {
      final r = f.faceWidth * 0.12;
      for (final c in [f.leftCheek, f.rightCheek]) {
        if (c == null) continue;
        final k = look.blushK;
        final grad = (double a) => ui.Gradient.radial(c, r, [look.blush!.withValues(alpha: a), look.blush!.withValues(alpha: 0)]);
        canvas.drawCircle(c, r, Paint()..shader = grad(0.55 * k)..blendMode = BlendMode.multiply);
        canvas.drawCircle(c, r, Paint()..shader = grad(0.22 * k));
      }
    }
    // Rouge à lèvres
    if (look.lips != null && f.upperLipTop.length > 3 && f.lowerLipBottom.length > 3) {
      final outer = _poly(_byAngle([...f.upperLipTop, ...f.lowerLipBottom]));
      final innerPts = [...f.upperLipBottom, ...f.lowerLipTop];
      final lips = innerPts.length > 3 ? Path.combine(PathOperation.difference, outer, _poly(_byAngle(innerPts))) : outer;
      _apply(canvas, lips, look.lips!, look.lipsK, blur: s * 0.5, tint: 0.35);
    }
  }

  /// Deux passes : « multiplier » pour garder la texture de la peau, puis une teinte légère
  /// pour que la couleur se voie aussi sur une peau foncée.
  void _apply(Canvas canvas, Path p, Color c, double k, {required double blur, double tint = 0.25}) {
    final mf = MaskFilter.blur(BlurStyle.normal, math.max(blur, 0.5));
    canvas.drawPath(p, Paint()..color = c.withValues(alpha: (0.6 * k).clamp(0, 1))..blendMode = BlendMode.multiply..maskFilter = mf);
    canvas.drawPath(p, Paint()..color = c.withValues(alpha: (tint * k).clamp(0, 1))..maskFilter = mf);
  }

  /// Zone de la paupière : du haut de l'œil jusqu'à ~60 % de la distance au sourcil.
  Path? _shadowPath(List<Offset> eye, List<Offset> browBottom) {
    if (eye.length < 6 || browBottom.length < 2) return null;
    final cy = eye.map((p) => p.dy).reduce((a, b) => a + b) / eye.length;
    final top = _byX(eye.where((p) => p.dy <= cy).toList());
    if (top.length < 3) return null;
    final brow = _byX(browBottom);
    double browY(double x) {
      if (x <= brow.first.dx) return brow.first.dy;
      if (x >= brow.last.dx) return brow.last.dy;
      for (var i = 0; i < brow.length - 1; i++) {
        final a = brow[i], b = brow[i + 1];
        if (x >= a.dx && x <= b.dx) return a.dy + (b.dy - a.dy) * (x - a.dx) / math.max(b.dx - a.dx, 0.001);
      }
      return brow.last.dy;
    }

    final lifted = top.map((p) => Offset(p.dx, p.dy + (browY(p.dx) - p.dy) * 0.6)).toList();
    return _poly([...top, ...lifted.reversed]);
  }

  static List<Offset> _byX(List<Offset> pts) => [...pts]..sort((a, b) => a.dx.compareTo(b.dx));

  /// Trie des points autour de leur centre (contour de la bouche).
  static List<Offset> _byAngle(List<Offset> pts) {
    final c = pts.reduce((a, b) => a + b) / pts.length.toDouble();
    return [...pts]..sort((a, b) => math.atan2(a.dy - c.dy, a.dx - c.dx).compareTo(math.atan2(b.dy - c.dy, b.dx - c.dx)));
  }

  static Path _poly(List<Offset> pts) => Path()..addPolygon(pts, true);

  @override
  bool shouldRepaint(MakeupPainter old) =>
      old.version != version || old.showMakeup != showMakeup || old.image != image || old.f != f;
}

/// Rend la photo maquillée en image PNG (largeur max [maxW]).
Future<Uint8List> renderLook(ui.Image image, MakeupFace f, MakeupLook look, {int maxW = 720}) async {
  final scale = math.min(1.0, maxW / f.width);
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec)..scale(scale);
  MakeupPainter(image, f, look).paint(canvas, Size(f.width.toDouble(), f.height.toDouble()));
  final out = await rec.endRecording().toImage((f.width * scale).round(), (f.height * scale).round());
  final bd = await out.toByteData(format: ui.ImageByteFormat.png);
  return bd!.buffer.asUint8List();
}
