# Catalogue général : ajouter ou changer des photos

Le catalogue que les clientes voient à l'ouverture de l'APK est rangé dans le dossier
`assets/catalogue/`.

## 1. Les photos

Chaque modèle a sa photo dans le dossier de sa catégorie :

| Catégorie  | Dossier                          |
|------------|----------------------------------|
| Coiffures  | `assets/catalogue/coiffures/`    |
| Ongles     | `assets/catalogue/ongles/`       |
| Maquillage | `assets/catalogue/maquillage/`   |
| Soins      | `assets/catalogue/soins/`        |
| Autres     | `assets/catalogue/autres/`       |

Le nom du fichier doit être **exactement** celui indiqué dans `catalogue.json`
(champ `photo`), par exemple `assets/catalogue/coiffures/box_braids_longues.jpg`.

Conseils :
- Photo en hauteur (portrait), environ **720 × 960 pixels**, en .jpg, **moins de 100 Ko**
  (compressez-la sur https://squoosh.app ou avec l'appli « Photo Compress »).
- Utilisez **vos propres photos** (prises au salon, avec l'accord de la cliente) ou des
  photos libres de droits (pexels.com, unsplash.com). Pas de photos copiées sur
  Pinterest, Instagram ou Facebook.
- Tant qu'une photo manque, l'app affiche un dessin à la place : rien ne plante.

## 2. La liste des modèles : `assets/catalogue/catalogue.json`

Chaque modèle ressemble à ceci :

```json
{
  "id": "box_braids_longues",
  "name": "Box braids longues",
  "category": "Coiffures",
  "photo": "assets/catalogue/coiffures/box_braids_longues.jpg",
  "faces": ["ovale", "rond", "coeur", "carre"],
  "description": "Tresses individuelles longues avec mèches.",
  "duration": "4 à 6 h"
}
```

- `id` : un nom unique, sans espace ni accent.
- `category` : `Coiffures`, `Ongles`, `Maquillage`, `Soins` ou `Autres`.
- `faces` : les formes de visage à qui le modèle va bien, parmi
  `ovale`, `rond`, `carre`, `coeur`, `long`, `losange`.
  Laissez `[]` si le modèle convient à tout le monde (ongles, maquillage…).

Après chaque changement : refaites l'APK (`flutter build apk --release --target-platform android-arm64`).
