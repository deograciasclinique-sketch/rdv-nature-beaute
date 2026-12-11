import 'face_analysis_result.dart';
import 'makeup_engine.dart';

export 'face_analysis_result.dart';
export 'makeup_engine.dart' show MakeupFace;

const bool faceAnalysisSupported = false;

Future<FaceAnalysis> analyzeFacePhoto(String path) async =>
    const FaceAnalysis(error: "L'analyse du selfie est disponible dans l'application Android. Choisissez votre forme ci-dessous.");

/// Essayage maquillage : disponible seulement dans l'APK Android.
Future<MakeupFace?> detectMakeupFace(String path) async => null;
