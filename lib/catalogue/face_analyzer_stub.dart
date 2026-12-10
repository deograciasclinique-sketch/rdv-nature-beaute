import 'face_analysis_result.dart';

export 'face_analysis_result.dart';

const bool faceAnalysisSupported = false;

Future<FaceAnalysis> analyzeFacePhoto(String path) async =>
    const FaceAnalysis(error: "L'analyse du selfie est disponible dans l'application Android. Choisissez votre forme ci-dessous.");
