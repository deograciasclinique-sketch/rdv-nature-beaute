import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image/image.dart' as img;

import '../utils.dart';
import 'catalogue_data.dart';

/// Modèles que les salons partagent dans le catalogue général (après validation de l'admin).
///
/// Stockage gratuit dans Firestore (forfait Spark), sans Firebase Storage :
///   catalogueShared/{salonId_modelId}        → fiche + petite vignette (~15 Ko)
///   catalogueSharedPhotos/{salonId_modelId}  → photo entière (chargée seulement sur la fiche)
/// status : 'pending' (en attente) · 'approved' (visible par tous) · 'rejected' (refusé)

final sharedCol = db.collection('catalogueShared');
final sharedPhotos = db.collection('catalogueSharedPhotos');

String sharedId(String salonId, String modelId) => '${salonId}_$modelId';

/// Catégorie du salon → catégorie du catalogue général.
String catalogueCategoryOf(String salonCategory) => switch (salonCategory) {
      'Ongles' => 'Ongles',
      'Maquillage' => 'Maquillage',
      'Soins' => 'Soins',
      'Autre' => 'Autres',
      _ => 'Coiffures',
    };

/// Petite vignette JPEG (240 px de large) pour que la liste se charge vite et consomme peu.
String makeThumb(String dataUri) {
  try {
    final i = dataUri.indexOf(',');
    final bytes = base64Decode(i >= 0 ? dataUri.substring(i + 1) : dataUri);
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return dataUri;
    final small = decoded.width > 240 ? img.copyResize(decoded, width: 240) : decoded;
    return 'data:image/jpeg;base64,${base64Encode(img.encodeJpg(small, quality: 60))}';
  } catch (_) {
    return dataUri;
  }
}

/// Le salon propose (ou re-propose après modification) un de ses modèles au catalogue.
/// Chaque modification repasse « en attente » pour être revalidée.
Future<void> shareModel({required J salon, required String modelId, required J model}) async {
  final id = sharedId('${salon['id']}', modelId);
  final photo = '${model['photo']}';
  final batch = db.batch();
  batch.set(sharedPhotos.doc(id), {'photo': photo, 'ownerId': salon['ownerId']});
  batch.set(sharedCol.doc(id), {
    'name': model['name'],
    'category': catalogueCategoryOf('${model['category'] ?? ''}'),
    'salonCategory': model['category'],
    'famille': model['famille'] ?? '',
    'description': model['description'] ?? '',
    'duration': model['duration'] ?? '',
    'faces': model['faces'] ?? [],
    'thumb': makeThumb(photo),
    'salonId': salon['id'],
    'salonName': salon['name'],
    'city': salon['city'] ?? '',
    'ownerId': salon['ownerId'],
    'status': 'pending',
    'updatedAt': FieldValue.serverTimestamp(),
  });
  await batch.commit();
}

Future<void> unshareModel(String salonId, String modelId) async {
  final id = sharedId(salonId, modelId);
  final batch = db.batch()
    ..delete(sharedCol.doc(id))
    ..delete(sharedPhotos.doc(id));
  await batch.commit();
}

CatalogueItem sharedToItem(J d) => CatalogueItem(
      id: 'shared:${d['id']}',
      sharedDocId: '${d['id']}',
      name: '${d['name']}',
      category: '${d['category'] ?? 'Autres'}',
      photo: '${d['thumb'] ?? ''}',
      description: '${d['description'] ?? ''}',
      duration: '${d['duration'] ?? ''}',
      faces: ((d['faces'] as List?) ?? const []).map((e) => '$e').toList(),
      salonName: '${d['salonName'] ?? ''}',
      famille: '${d['famille'] ?? ''}',
      salonCategory: '${d['salonCategory'] ?? ''}',
    );

/// Modèles des salons validés par l'admin (les plus récents d'abord).
Future<List<CatalogueItem>> loadSharedApproved() async {
  try {
    final q = await sharedCol.where('status', isEqualTo: 'approved').limit(150).get();
    final list = q.docs.map(docMap).toList()
      ..sort((a, b) {
        final x = a['approvedAt'], y = b['approvedAt'];
        if (x is Timestamp && y is Timestamp) return y.compareTo(x);
        return 0;
      });
    return list.map(sharedToItem).toList();
  } catch (_) {
    return [];
  }
}

/// Photo entière d'un modèle partagé (sinon la vignette).
Future<CatalogueItem> withFullPhoto(CatalogueItem it) async {
  if (it.sharedDocId == null) return it;
  try {
    final s = await sharedPhotos.doc(it.sharedDocId).get();
    final p = s.data()?['photo'];
    if (p is String && p.isNotEmpty) return it.copyWithPhoto(p);
  } catch (_) {}
  return it;
}

Future<CatalogueItem?> sharedItemById(String docId) async {
  try {
    final s = await sharedCol.doc(docId).get();
    if (!s.exists || s.data()?['status'] != 'approved') return null;
    return sharedToItem(docMap(s));
  } catch (_) {
    return null;
  }
}
