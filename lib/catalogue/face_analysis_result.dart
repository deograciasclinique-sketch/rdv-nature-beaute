/// Résultat de l'analyse d'un selfie.
class FaceAnalysis {
  final String? shapeId; // ovale, rond, carre, coeur, long, losange
  final String? error; // message à montrer si l'analyse n'a pas marché
  const FaceAnalysis({this.shapeId, this.error});
}

/// Choisit la forme du visage à partir de 4 mesures prises sur le contour du visage :
/// largeur du front, des pommettes, de la mâchoire, et hauteur du visage.
/// Ce n'est qu'une estimation : la cliente peut toujours corriger.
String classifyFace({required double forehead, required double cheeks, required double jaw, required double length}) {
  final r = length / cheeks; // allongement
  final f = forehead / cheeks;
  final j = jaw / cheeks;
  if (r >= 1.45) return 'long';
  if (f >= 0.97 && j >= 0.90) return 'carre';
  if (r < 1.15 && j >= 0.90) return 'carre';
  if (f - j >= 0.12) return 'coeur';
  if (f < 0.86 && j < 0.84) return 'losange';
  if (r < 1.18) return 'rond';
  return 'ovale';
}
