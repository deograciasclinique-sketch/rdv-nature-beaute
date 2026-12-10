// Sur Android : analyse du selfie avec Google ML Kit (gratuit, sur le téléphone).
// Sur le web (iPhone) : pas d'analyse, la cliente choisit sa forme à la main.
export 'face_analyzer_stub.dart' if (dart.library.io) 'face_analyzer_mlkit.dart';
