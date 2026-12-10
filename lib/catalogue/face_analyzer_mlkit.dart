import 'dart:math' as math;

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import 'face_analysis_result.dart';

export 'face_analysis_result.dart';

const bool faceAnalysisSupported = true;

/// Analyse un selfie directement sur le téléphone (aucune photo n'est envoyée sur internet).
Future<FaceAnalysis> analyzeFacePhoto(String path) async {
  final detector = FaceDetector(
    options: FaceDetectorOptions(enableContours: true, performanceMode: FaceDetectorMode.accurate),
  );
  try {
    final faces = [...await detector.processImage(InputImage.fromFilePath(path))];
    if (faces.isEmpty) {
      return const FaceAnalysis(error: 'Aucun visage trouvé. Reprenez la photo bien en face, avec une bonne lumière.');
    }
    // Le plus grand visage de la photo
    faces.sort((a, b) => (b.boundingBox.width * b.boundingBox.height).compareTo(a.boundingBox.width * a.boundingBox.height));
    final face = faces.first;
    if ((face.headEulerAngleY ?? 0).abs() > 15) {
      return const FaceAnalysis(error: 'Regardez bien droit vers le téléphone, puis reprenez la photo.');
    }
    final contour = face.contours[FaceContourType.face]?.points ?? const [];
    if (contour.length < 20) {
      return const FaceAnalysis(error: "Le contour du visage n'est pas visible. Dégagez le visage (cheveux, foulard) et reprenez la photo.");
    }

    // Redresse le visage si la tête est penchée (angle donné par les deux yeux).
    var angle = 0.0;
    final le = face.contours[FaceContourType.leftEye]?.points ?? const [];
    final re = face.contours[FaceContourType.rightEye]?.points ?? const [];
    if (le.isNotEmpty && re.isNotEmpty) {
      final a = _center(le), b = _center(re);
      angle = math.atan2(b.y - a.y, b.x - a.x);
      if (angle > math.pi / 2) angle -= math.pi;
      if (angle < -math.pi / 2) angle += math.pi;
    }
    final c = _center(contour);
    final cosA = math.cos(-angle), sinA = math.sin(-angle);
    final pts = contour.map((p) {
      final dx = p.x - c.x, dy = p.y - c.y;
      return math.Point<double>(dx * cosA - dy * sinA, dx * sinA + dy * cosA);
    }).toList();

    final top = pts.map((p) => p.y).reduce(math.min);
    final bottom = pts.map((p) => p.y).reduce(math.max);
    final length = bottom - top;
    double widthAt(double ratio) => _widthAt(pts, top + length * ratio);
    final forehead = widthAt(0.25), cheeks = math.max(widthAt(0.45), widthAt(0.5)), jaw = widthAt(0.75);
    if (cheeks <= 0 || forehead <= 0 || jaw <= 0) {
      return const FaceAnalysis(error: 'Mesure impossible. Reprenez la photo bien en face.');
    }
    return FaceAnalysis(shapeId: classifyFace(forehead: forehead, cheeks: cheeks, jaw: jaw, length: length));
  } catch (e) {
    return FaceAnalysis(error: 'Analyse impossible : $e');
  } finally {
    await detector.close();
  }
}

math.Point<double> _center(List<math.Point<int>> pts) {
  var x = 0.0, y = 0.0;
  for (final p in pts) {
    x += p.x;
    y += p.y;
  }
  return math.Point(x / pts.length, y / pts.length);
}

/// Largeur du contour (polygone fermé) à la hauteur y.
double _widthAt(List<math.Point<double>> pts, double y) {
  final xs = <double>[];
  for (var i = 0; i < pts.length; i++) {
    final a = pts[i], b = pts[(i + 1) % pts.length];
    if ((a.y <= y && b.y > y) || (b.y <= y && a.y > y)) {
      xs.add(a.x + (y - a.y) * (b.x - a.x) / (b.y - a.y));
    }
  }
  if (xs.length < 2) return 0;
  return xs.reduce(math.max) - xs.reduce(math.min);
}
