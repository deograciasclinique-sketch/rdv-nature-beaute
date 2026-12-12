# =====================================================================
#  ÉTAPE 2 - Préparer le projet, connecter Firebase et construire l'APK
#  RDV NATURE ET BEAUTÉ   (à lancer depuis le dossier du projet)
# =====================================================================
$ErrorActionPreference = 'Continue'
Set-Location -Path $PSScriptRoot
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
function Titre($t) { Write-Host ""; Write-Host "==== $t ====" -ForegroundColor Magenta }
function Stop-Erreur($t) { Write-Host ""; Write-Host "ERREUR : $t" -ForegroundColor Red; Write-Host "Envoyez une capture de cette fenêtre à Claude."; exit 1 }
function Ecrire($chemin, $texte) { [IO.File]::WriteAllText((Join-Path $PSScriptRoot $chemin), $texte) }  # UTF-8 sans BOM

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { Stop-Erreur "Flutter introuvable. Lancez d'abord 1_INSTALLER_OUTILS.bat puis redémarrez le PC." }

Titre "Licences Android (répondez y puis Entrée à chaque question)"
flutter doctor --android-licenses

Titre "Création du dossier android"
if (-not (Test-Path 'android')) {
  flutter create --org com.rdvnaturebeaute --project-name rdv_nature_beaute --platforms android .
  if ($LASTEXITCODE -ne 0) { Stop-Erreur "flutter create a échoué." }
} else { Write-Host "  déjà présent" }

Titre "Configuration Android (permissions, minSdk 23, desugaring)"
Copy-Item 'android_a_copier\AndroidManifest.xml' 'android\app\src\main\AndroidManifest.xml' -Force
if (Test-Path 'android\app\build.gradle.kts') {
  $f = 'android\app\build.gradle.kts'
  $t = Get-Content $f -Raw
  if ($t -notmatch 'isCoreLibraryDesugaringEnabled') { $t = $t -replace '(compileOptions\s*\{)', "`$1`r`n        isCoreLibraryDesugaringEnabled = true" }
  $t = $t -replace 'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 23'
  if ($t -notmatch 'desugar_jdk_libs') { $t = $t.TrimEnd() + "`r`n`r`ndependencies {`r`n    coreLibraryDesugaring(`"com.android.tools:desugar_jdk_libs:2.1.4`")`r`n}`r`n" }
  Ecrire $f $t
} elseif (Test-Path 'android\app\build.gradle') {
  $f = 'android\app\build.gradle'
  $t = Get-Content $f -Raw
  if ($t -notmatch 'coreLibraryDesugaringEnabled') { $t = $t -replace '(compileOptions\s*\{)', "`$1`r`n        coreLibraryDesugaringEnabled true" }
  $t = $t -replace 'minSdkVersion\s+flutter\.minSdkVersion', 'minSdkVersion 23'
  $t = $t -replace 'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 23'
  if ($t -notmatch 'desugar_jdk_libs') { $t = $t.TrimEnd() + "`r`n`r`ndependencies {`r`n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'`r`n}`r`n" }
  Ecrire $f $t
} else { Stop-Erreur "Fichier build.gradle introuvable dans android\app." }
Write-Host "  OK" -ForegroundColor Green

Titre "Téléchargement des bibliothèques"
flutter pub get
if ($LASTEXITCODE -ne 0) { Stop-Erreur "flutter pub get a échoué." }

Titre "Connexion à Firebase"
if ((Get-Content 'lib\firebase_options.dart' -Raw) -match 'COLLEZ_ICI') {
  if (-not (Get-Command firebase -ErrorAction SilentlyContinue)) { npm install -g firebase-tools }
  dart pub global activate flutterfire_cli
  $env:Path += ";$env:APPDATA\npm;$env:LOCALAPPDATA\Pub\Cache\bin"
  Write-Host ""
  Write-Host "Une page Google va s'ouvrir : connectez-vous avec le compte Google de votre projet Firebase." -ForegroundColor Yellow
  firebase login
  Write-Host ""
  Write-Host "Choisissez votre projet Firebase avec les flèches puis Entrée." -ForegroundColor Yellow
  flutterfire configure --platforms=android --android-package-name=com.rdvnaturebeaute.rdv_nature_beaute
  if ((Get-Content 'lib\firebase_options.dart' -Raw) -match 'COLLEZ_ICI') { Stop-Erreur "La configuration Firebase n'a pas été créée." }
} else { Write-Host "  déjà connecté" }

Titre "Icône de l'application"
dart run flutter_launcher_icons

Titre "Construction de l'APK (5 à 15 minutes la première fois)"
# Un seul APK pour les téléphones récents et anciens (--split-per-abi entre en conflit
# avec les abiFilters ajoutés par les versions récentes de Flutter).
flutter build apk --release --target-platform android-arm,android-arm64
if ($LASTEXITCODE -ne 0) { Stop-Erreur "La construction de l'APK a échoué. Faites défiler vers le haut et envoyez les 30 dernières lignes rouges à Claude." }

$sortie = Join-Path $PSScriptRoot 'build\app\outputs\flutter-apk'
Write-Host ""
Write-Host "=====================================================================" -ForegroundColor Green
Write-Host " APK PRÊT !  Fichier à installer sur la plupart des téléphones :" -ForegroundColor Green
Write-Host "   app-release.apk  (convient aux téléphones récents et anciens)"
Write-Host "=====================================================================" -ForegroundColor Green
explorer $sortie
