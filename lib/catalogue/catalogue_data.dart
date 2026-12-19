import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'shared_catalogue.dart';

/// Un modèle du catalogue général (photos rangées dans l'APK, dossier assets/catalogue).
class CatalogueItem {
  final String id;
  final String name;
  final String category; // Coiffures, Ongles, Maquillage, Soins, Autres
  /// Photo : chemin dans l'APK (assets/catalogue/…) ou photo d'un salon (data:image/…).
  final String photo;
  final String description;
  final String duration;
  final List<String> faces; // formes de visage conseillées ; vide = convient à toutes
  /// Famille du modèle (nappy, tresses, nattes…), voir families.dart ; vide = devinée.
  final String famille;
  /// Catégorie choisie par le salon (Tresses, Tissage…), pour deviner la famille.
  final String salonCategory;

  /// Modèle partagé par un salon (catalogueShared/{sharedDocId}), sinon null.
  final String? sharedDocId;
  final String salonName;

  const CatalogueItem({
    required this.id,
    required this.name,
    required this.category,
    required this.photo,
    this.description = '',
    this.duration = '',
    this.faces = const [],
    this.sharedDocId,
    this.salonName = '',
    this.famille = '',
    this.salonCategory = '',
  });

  CatalogueItem copyWithPhoto(String p) => CatalogueItem(
        id: id,
        name: name,
        category: category,
        photo: p,
        description: description,
        duration: duration,
        faces: faces,
        sharedDocId: sharedDocId,
        salonName: salonName,
        famille: famille,
        salonCategory: salonCategory,
      );

  /// Valeur stockée dans un rendez-vous (lisible par PhotoBox).
  String get photoRef => photo.startsWith('data:') || photo.startsWith('http') ? photo : 'asset:$photo';

  bool suits(String? face) => face == null || faces.isEmpty || faces.contains(face);

  factory CatalogueItem.fromJson(Map<String, dynamic> j) => CatalogueItem(
        id: '${j['id']}',
        name: '${j['name']}',
        category: '${j['category'] ?? 'Autres'}',
        photo: '${j['photo'] ?? ''}',
        description: '${j['description'] ?? ''}',
        duration: '${j['duration'] ?? ''}',
        faces: ((j['faces'] as List?) ?? const []).map((e) => '$e').toList(),
        famille: '${j['famille'] ?? ''}',
      );
}

const catalogueCategories = ['Coiffures', 'Ongles', 'Maquillage', 'Soins', 'Autres'];

const categoryEmoji = {
  'Coiffures': '💇🏾‍♀️',
  'Ongles': '💅🏾',
  'Maquillage': '💄',
  'Soins': '🧴',
  'Autres': '✨',
};

List<CatalogueItem>? _cache;

/// Lit la liste des modèles dans assets/catalogue/catalogue.json.
Future<List<CatalogueItem>> loadCatalogue() async {
  if (_cache != null) return _cache!;
  try {
    final raw = await rootBundle.loadString('assets/catalogue/catalogue.json');
    final list = (jsonDecode(raw) as List).map((e) => CatalogueItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    _cache = list;
  } catch (_) {
    _cache = [];
  }
  return _cache!;
}

Future<CatalogueItem?> catalogueItemById(String id) async {
  if (id.startsWith('shared:')) return sharedItemById(id.substring(7));
  for (final it in await loadCatalogue()) {
    if (it.id == id) return it;
  }
  return null;
}

// ---------- Préférences gardées sur le téléphone (même sans compte) ----------
const _kFace = 'faceShape';
const _kPending = 'pendingCatalogueItem';
const _kFavs = 'catalogueFavorites';

Future<String?> getFaceShape() async => (await SharedPreferences.getInstance()).getString(_kFace);

Future<void> setFaceShape(String? id) async {
  final p = await SharedPreferences.getInstance();
  if (id == null) {
    await p.remove(_kFace);
  } else {
    await p.setString(_kFace, id);
  }
}

/// Modèle choisi avant d'avoir un compte : on le propose au salon après la connexion.
Future<String?> takePendingItem() async {
  final p = await SharedPreferences.getInstance();
  final v = p.getString(_kPending);
  if (v != null) await p.remove(_kPending);
  return v;
}

Future<void> setPendingItem(String id) async => (await SharedPreferences.getInstance()).setString(_kPending, id);

Future<Set<String>> getFavorites() async =>
    ((await SharedPreferences.getInstance()).getStringList(_kFavs) ?? const []).toSet();

Future<Set<String>> toggleFavorite(String id) async {
  final p = await SharedPreferences.getInstance();
  final s = (p.getStringList(_kFavs) ?? <String>[]).toSet();
  if (!s.remove(id)) s.add(id);
  await p.setStringList(_kFavs, s.toList());
  return s;
}
