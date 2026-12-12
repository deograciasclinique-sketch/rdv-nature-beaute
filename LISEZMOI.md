# RDV NATURE ET BEAUTÉ – version Flutter

## Nouveautés « Pack Salon Plein » (décembre 2026)

- **Réservation sans compte** : la cliente ouvre le lien du salon (`https://rdv-nature-et-beaute.netlify.app/?salon=CODE`)
  ou scanne son QR code, voit le catalogue et réserve avec seulement son nom et son numéro WhatsApp.
  Sur l'écran de connexion, le bouton « Je suis cliente » fait la même chose.
- **Lien et QR code du salon** dans la carte « Code de votre salon » du gérant (à coller dans le statut WhatsApp, à imprimer).
- **Coiffeuses** : leurs prénoms dans les réglages du salon ; la cliente choisit sa coiffeuse, le gérant voit le planning de chacune
  dans « Rendez-vous » et envoie la confirmation sur WhatsApp en un geste.
- **Offre de lancement** : un salon qui s'inscrit est gratuit jusqu'au 31 décembre 2026 (sinon 14 jours) ; abonnement annuel à 25 000 F.

**À faire une fois dans Firebase** : Authentication → Méthodes de connexion → activer **Anonyme**,
puis Firestore → Règles → coller le nouveau `firestore.rules` → Publier.
Ensuite reconstruire l'APK (`2_PREPARER_ET_CONSTRUIRE.bat`) et la version web (`flutter build web`, puis déposer `build/web` sur Netlify).

## ⚡ Méthode rapide (recommandée) : 2 doubles-clics

**Avant de commencer :** créez votre projet sur https://console.firebase.google.com (gratuit), puis :
- **Authentication** → activez **E-mail/Mot de passe** ET **Anonyme** (indispensable pour que les clientes réservent sans compte)
- **Firestore Database** → créez la base → onglet **Règles** → collez le contenu de `firestore.rules` → **Publier**

Ensuite :
1. Décompressez le zip dans un dossier **sans espace ni accent**, par exemple `C:\projets\rdv_nature_beaute`
2. Double-cliquez sur **`1_INSTALLER_OUTILS.bat`** (installe Git, Node.js, Android Studio et Flutter, en 20 à 40 minutes selon la connexion)
   - Si Windows affiche « Windows a protégé votre ordinateur » : **Informations complémentaires → Exécuter quand même**
   - À la fin, suivez les 3 consignes jaunes (premier lancement d'Android Studio)
3. **Redémarrez le PC**
4. Double-cliquez sur **`2_PREPARER_ET_CONSTRUIRE.bat`**. Le script :
   - accepte les licences Android (tapez `y` puis Entrée à chaque question)
   - crée la partie Android et applique toutes les modifications (permissions, minSdk 23…)
   - vous connecte à Firebase (une page Google s'ouvre) et vous fait choisir votre projet
   - fabrique l'icône et **construit l'APK**, puis ouvre le dossier où il se trouve
5. Installez **`app-arm64-v8a-release.apk`** sur les téléphones (par WhatsApp ou par câble USB)

En cas d'erreur, la fenêtre reste ouverte : envoyez une capture ou les dernières lignes rouges à Claude.

---

## Méthode manuelle (si les scripts ne fonctionnent pas)

C'est la même application que la version Expo (cliente, salon, administrateur), réécrite en **Flutter**.
Elle utilise **la même base Firebase et la même structure de données** : les deux versions sont compatibles.

---

## 1. Installer les outils sur votre PC Windows (une seule fois)

1. **Flutter** (version **3.27 ou plus récente**) : https://docs.flutter.dev/get-started/install/windows/mobile
   - Décompressez Flutter dans `C:\flutter`, puis ajoutez `C:\flutter\bin` au **PATH** de Windows
2. **Android Studio** : https://developer.android.com/studio
   - Au premier lancement, laissez-le installer le SDK Android
   - Dans *More Actions → SDK Manager → SDK Tools*, cochez **Android SDK Command-line Tools**
3. **Node.js** (nécessaire pour l'outil Firebase) : https://nodejs.org
4. Ouvrez **PowerShell** et tapez :
   ```
   flutter doctor --android-licenses
   flutter doctor
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   ```
   `flutter doctor` doit afficher ✓ pour Flutter et pour Android toolchain.

## 2. Préparer le projet

Décompressez le zip (par exemple dans `C:\projets\rdv_nature_beaute`), puis, dans PowerShell :

```
cd C:\projets\rdv_nature_beaute
flutter create --org com.rdvnaturebeaute --project-name rdv_nature_beaute --platforms android .
flutter pub get
```
(`flutter create` ajoute le dossier `android/` ; il ne remplace pas les fichiers de `lib/`.)

**Copiez** `android_a_copier\AndroidManifest.xml` **par-dessus** `android\app\src\main\AndroidManifest.xml`.

Ouvrez ensuite `android\app\build.gradle.kts` (ou `build.gradle`) avec le Bloc-notes et faites 3 modifications :

```kotlin
android {
    ...
    compileOptions {
        isCoreLibraryDesugaringEnabled = true        // ← AJOUTER cette ligne
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }
    defaultConfig {
        ...
        minSdk = 23                                  // ← REMPLACER flutter.minSdkVersion par 23
        ...
    }
}

dependencies {                                       // ← AJOUTER ce bloc à la fin du fichier
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```
> Si votre fichier s'appelle `build.gradle` (sans `.kts`), écrivez plutôt :
> `coreLibraryDesugaringEnabled true`, `minSdkVersion 23` et
> `coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'`.

## 3. Connecter Firebase (gratuit, sans carte bancaire)

1. https://console.firebase.google.com → créez le projet (ou réutilisez celui de la version Expo)
2. **Authentication** → activez **E-mail/Mot de passe**
3. **Firestore Database** → créez la base → onglet **Règles** → collez `firestore.rules` → **Publier**
4. Dans PowerShell, dans le dossier du projet :
   ```
   firebase login
   flutterfire configure
   ```
   Choisissez votre projet, puis cochez **android** uniquement. Cette commande crée automatiquement
   `lib/firebase_options.dart` et `android/app/google-services.json`.

## 4. Icône, test et APK

```
dart run flutter_launcher_icons
flutter run                  (téléphone branché en USB, « Débogage USB » activé)
flutter build apk --release
```
L'APK est ici : `build\app\outputs\flutter-apk\app-release.apk`. Envoyez-le par WhatsApp ou par clé USB, puis installez-le.

> Pour un APK plus léger : `flutter build apk --release --split-per-abi`, puis donnez le fichier
> `app-arm64-v8a-release.apk` (il convient à la plupart des téléphones récents).

## 5. Devenir administrateur
1. Créez votre compte dans l'app (en tant que **Salon** : une cliente a besoin du code d'un salon pour s'inscrire)
2. Dans Firebase → Firestore → `users` → votre document → changez `role` en `admin`
3. Dans l'app, ouvrez **Menu → Administration** et renseignez vos numéros Orange Money, Moov et Wave, ainsi que votre WhatsApp

## 6. Publier une mise à jour
1. Dans `pubspec.yaml`, augmentez `version:` (par ex. `1.1.0+2`)
2. `flutter build apk --release`, puis mettez l'APK en ligne (Google Drive en « Tous les utilisateurs disposant du lien », par exemple)
3. Administration → Paramètres & version → indiquez la version `1.1.0`, le lien et les nouveautés
4. Tous les utilisateurs verront « Nouvelle version disponible » dans leur menu **Mises à jour**

---

## Code du salon (chaque cliente ne voit que SON salon)
- Chaque salon reçoit automatiquement un **code à 6 caractères** (ex : `K7M2QX`), sans 0/O ni 1/I pour éviter les erreurs.
- Le gérant le voit sur son **Bilan** et dans **Menu**, avec les boutons **Copier**, **Partager** et **WhatsApp** (message prêt à envoyer à ses clientes).
- À l'inscription, la cliente choisit « Cliente » et **saisit le code** : elle arrive directement sur ce salon et ne voit aucun autre salon.
- Les clientes déjà inscrites sans code voient l'écran « Code de votre salon » à leur prochaine ouverture.
- La cliente peut changer de salon : **Compte → Mon salon → saisir un autre code**.
- Les salons déjà inscrits reçoivent leur code tout seuls à la prochaine ouverture de l'app par le gérant.
- ⚠️ **Après cette mise à jour, recollez le contenu de `firestore.rules` dans Firebase → Firestore → Règles → Publier.**
  Sans cela, la création des codes est refusée.

## Notifications sonores dans cette version
| Quand | Qui reçoit |
|---|---|
| Nouvelle demande de RDV / commande avec photo | 🔔 le salon |
| Annulation par la cliente | 🔔 le salon |
| RDV confirmé / refusé / terminé | 🔔 la cliente |
| La veille à 18 h, puis 2 h avant le RDV | ⏰ la cliente (rappel programmé sur le téléphone, même sans internet) |

⚠️ Les alertes « nouvelle demande » et « RDV confirmé » sonnent **quand l'application est ouverte ou vient d'être mise en arrière-plan**.
Pour qu'elles arrivent **même quand l'application est complètement fermée**, il faut un petit serveur d'envoi
(prochaine étape possible, gratuit avec Cloudflare Workers, sans carte bancaire).

## En cas d'erreur à la compilation
- Copiez **le message d'erreur complet** (les 30 dernières lignes) et envoyez-le-moi
- Un message qui parle de **ndkVersion** : ajoutez dans `android { ... }` la ligne `ndkVersion = "27.0.12077973"` (ou la version indiquée dans le message)
- Un message **minSdk** : vérifiez que vous avez bien mis `minSdk = 23`
