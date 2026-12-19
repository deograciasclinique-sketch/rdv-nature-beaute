import 'catalogue_data.dart';

/// Une famille de modèles : tous les Nappy ensemble, toutes les tresses ensemble…
class Famille {
  final String id;
  final String label;
  final String emoji;
  final String category; // Coiffures, Ongles, Maquillage, Soins, Autres
  final String sub; // petite explication
  /// Mots qui rangent automatiquement un modèle de salon dans cette famille.
  final List<String> keywords;
  const Famille(this.id, this.label, this.emoji, this.category, this.sub, this.keywords);
}

const familles = <Famille>[
  Famille('nappy', 'Nappy / Naturel', '🌀', 'Coiffures', 'Cheveux crépus naturels, sans défrisage',
      ['nappy', 'napi', 'nappi', 'naturel', 'naturelle', 'afro', 'twa', 'puff', 'bantu', 'wash and go', 'twist out', 'twist-out', 'braid out', 'braid-out', 'flexi', 'crépu']),
  Famille('tresses', 'Tresses', '🧶', 'Coiffures', 'Box braids, knotless, fulani…',
      ['tresse', 'braid', 'knotless', 'fulani', 'goddess', 'boho', 'tribal', 'cornrow']),
  Famille('nattes', 'Nattes collées', '〰️', 'Coiffures', 'Nattes au ras de la tête, avec ou sans mèches',
      ['natte', 'nattes', 'collée', 'collées', 'ghana', 'stitch']),
  Famille('twists', 'Vanilles / Twists', '🌿', 'Coiffures', 'Vanilles, twists passion, sénégalaises',
      ['vanille', 'twist', 'sénégal', 'senegal', 'passion', 'spring', 'marley']),
  Famille('locks', 'Locks', '🪢', 'Coiffures', 'Locks, faux locks, butterfly locs',
      ['lock', 'locs', 'dread', 'butterfly', 'sisterlock']),
  Famille('tissage', 'Tissages', '💁🏾‍♀️', 'Coiffures', 'Tissages lisses, bouclés, avec closure',
      ['tissage', 'weave', 'closure', 'frontal', 'rajout', 'extension']),
  Famille('perruque', 'Perruques', '👩🏾', 'Coiffures', 'Pose et coiffage de perruques',
      ['perruque', 'wig', 'lace']),
  Famille('chignon', 'Chignons & attaches', '🎀', 'Coiffures', 'Chignons, queues de cheval, coiffures de fête',
      ['chignon', 'queue de cheval', 'ponytail', 'attache', 'bun', 'mariage', 'mariée']),
  Famille('coupe', 'Coupes', '✂️', 'Coiffures', 'Coupes courtes, carrés, dégradés',
      ['coupe', 'carré', 'carre', 'dégradé', 'degrade', 'court', 'courte', 'pixie']),
  Famille('lisse', 'Défrisage & lissage', '🔥', 'Coiffures', 'Défrisage, brushing, lissage',
      ['défris', 'defris', 'brushing', 'lissage', 'lisse', 'relaxer', 'mise en plis']),
  Famille('crochet', 'Crochet braids', '🪝', 'Coiffures', 'Mèches posées au crochet',
      ['crochet']),
  Famille('couleur', 'Couleurs', '🎨', 'Coiffures', 'Colorations, mèches, balayages',
      ['couleur', 'coloration', 'balayage', 'blond', 'ombré', 'ombre', 'teinture']),
  Famille('vernis', 'Vernis', '💅🏾', 'Ongles', 'Vernis classique ou semi-permanent', ['vernis', 'semi']),
  Famille('gel', 'Gel & capsules', '💎', 'Ongles', 'Pose de gel, faux ongles, capsules', ['gel', 'capsule', 'faux ongle', 'résine', 'acryl']),
  Famille('nailart', 'Nail art', '🌸', 'Ongles', 'Décors, french, strass', ['nail art', 'french', 'strass', 'décor', 'dessin']),
  Famille('makeup_jour', 'Maquillage naturel', '🌤️', 'Maquillage', 'Pour la journée, léger', ['naturel', 'jour', 'nude', 'léger']),
  Famille('makeup_soiree', 'Soirée & fête', '🌙', 'Maquillage', 'Maquillage intense pour les sorties', ['soirée', 'soiree', 'fête', 'glam', 'smoky']),
  Famille('makeup_mariee', 'Mariée', '👰🏾‍♀️', 'Maquillage', 'Mariages, dot, cérémonies', ['mariée', 'mariee', 'mariage', 'dot', 'cérémonie']),
];

Famille? familleById(String? id) {
  for (final f in familles) {
    if (f.id == id) return f;
  }
  return null;
}

/// Familles d'une catégorie (Coiffures, Ongles…).
List<Famille> famillesOf(String category) => familles.where((f) => f.category == category).toList();

/// Famille d'un modèle : celle qu'il indique, sinon devinée d'après son nom et sa description.
Famille? familleOf(CatalogueItem it) {
  final direct = familleById(it.famille);
  if (direct != null) return direct;
  final text = '${it.name} ${it.salonCategory} ${it.description}'.toLowerCase();
  // le nom compte en premier : « Nattes collées avec mèches » est une natte, pas un tissage
  final name = it.name.toLowerCase();
  for (final src in [name, text]) {
    for (final f in familles) {
      if (f.category != it.category) continue;
      if (f.keywords.any((k) => src.contains(k))) return f;
    }
  }
  return null;
}
