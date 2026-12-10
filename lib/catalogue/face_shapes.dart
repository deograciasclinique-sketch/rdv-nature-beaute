/// Les 6 formes de visage et les conseils associés.
class FaceShape {
  final String id;
  final String label;
  final String howTo; // comment se reconnaître dans le miroir
  final List<String> hairYes;
  final List<String> hairNo;
  final String makeup;
  const FaceShape(this.id, this.label, this.howTo, this.hairYes, this.hairNo, this.makeup);
}

const faceShapes = <FaceShape>[
  FaceShape(
    'ovale',
    'Ovale',
    'Visage un peu plus long que large, front légèrement plus large que le menton, contours doux.',
    ['Presque toutes les coiffures vous vont', 'Tresses longues ou courtes, chignons, coupes courtes'],
    ['Rien de particulier : osez !'],
    'Mettez en valeur vos traits naturels : teint unifié, un peu de blush sur les pommettes.',
  ),
  FaceShape(
    'rond',
    'Rond',
    'Visage aussi large que long, joues pleines, menton arrondi, pas d\'angles.',
    ['Volume en hauteur (chignon haut, tresses relevées)', 'Raie sur le côté', 'Tresses longues qui tombent devant les épaules'],
    ['Beaucoup de volume sur les côtés', 'Coupe arrondie qui s\'arrête au niveau des joues'],
    'Un léger contouring sous les pommettes et le long des joues affine le visage.',
  ),
  FaceShape(
    'carre',
    'Carré',
    'Front, pommettes et mâchoire presque de la même largeur, mâchoire marquée.',
    ['Ondulations et boucles qui adoucissent', 'Longueur sous la mâchoire', 'Raie sur le côté, mèches sur le visage'],
    ['Frange bien droite', 'Coupe qui s\'arrête pile à la mâchoire'],
    'Adoucissez les angles de la mâchoire avec un ton plus foncé, et un blush arrondi.',
  ),
  FaceShape(
    'coeur',
    'Cœur',
    'Front large, pommettes hautes, menton fin et pointu.',
    ['Volume au niveau du menton (carré long, boucles en bas)', 'Frange de côté', 'Longueur mi-longue'],
    ['Gros volume sur le dessus de la tête', 'Cheveux tirés en arrière très serrés'],
    'Un peu de lumière sur le menton, et un ton plus foncé sur les côtés du front.',
  ),
  FaceShape(
    'long',
    'Long',
    'Visage nettement plus long que large, front haut, joues droites.',
    ['Volume sur les côtés (afro, vanilles, boucles)', 'Frange', 'Longueur mi-longue'],
    ['Cheveux très longs et plats', 'Chignon très haut qui allonge encore'],
    'Blush posé à l\'horizontale sur les joues, ton plus foncé en haut du front et sous le menton.',
  ),
  FaceShape(
    'losange',
    'Losange',
    'Pommettes larges et hautes, front et menton étroits.',
    ['Frange ou volume au front', 'Volume au niveau du menton', 'Cheveux derrière les oreilles'],
    ['Volume au niveau des pommettes', 'Raie bien au milieu avec cheveux plats'],
    'Illuminez le front et le menton, restez léger sur le blush des pommettes.',
  ),
];

FaceShape? faceShapeById(String? id) {
  for (final f in faceShapes) {
    if (f.id == id) return f;
  }
  return null;
}
