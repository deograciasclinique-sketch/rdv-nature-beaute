# RDV NATURE ET BEAUTÉ – construction de la VERSION WEB installable (iPhone, navigateurs)
$ErrorActionPreference = "Continue"
Set-Location -Path $PSScriptRoot
$env:Path += ";$env:APPDATA\npm;$env:LOCALAPPDATA\Pub\Cache\bin"

function Titre($t) { Write-Host ""; Write-Host "==== $t ====" -ForegroundColor Magenta }
function Stop-Erreur($t) { Write-Host ""; Write-Host "ERREUR : $t" -ForegroundColor Red; Write-Host "Envoyez une capture de cette fenêtre à Claude."; exit 1 }

Titre "Téléchargement des bibliothèques"
flutter pub get
if ($LASTEXITCODE -ne 0) { Stop-Erreur "flutter pub get a échoué." }

Titre "Connexion de la version web à Firebase"
if ((Get-Content 'lib\firebase_options.dart' -Raw) -notmatch 'FirebaseOptions web') {
  if (-not (Get-Command firebase -ErrorAction SilentlyContinue)) { npm install -g firebase-tools }
  dart pub global activate flutterfire_cli
  Write-Host "Si une page Google s'ouvre, connectez-vous avec le compte de votre projet Firebase." -ForegroundColor Yellow
  firebase login
  flutterfire configure --project=rdv-nature-et-beaute --platforms=android,web --android-package-name=com.rdvnaturebeaute.rdv_nature_beaute --yes
  if ((Get-Content 'lib\firebase_options.dart' -Raw) -notmatch 'FirebaseOptions web') { Stop-Erreur "La configuration web de Firebase n'a pas été créée." }
} else { Write-Host "  déjà fait" }

Titre "Construction de la version web (2 à 5 minutes)"
flutter build web --release
if ($LASTEXITCODE -ne 0) { Stop-Erreur "La construction web a échoué." }

Titre "TERMINÉ"
Write-Host "La version web est dans : build\web" -ForegroundColor Green
Write-Host ""
Write-Host "Pour la mettre en ligne (gratuit) :" -ForegroundColor Yellow
Write-Host " 1. Ouvrez https://app.netlify.com/drop (première fois) ou votre site Netlify > Deploys"
Write-Host " 2. Glissez le dossier build\web qui va s'ouvrir"
Write-Host " 3. Dans Firebase > Authentication > Paramètres > Domaines autorisés, ajoutez l'adresse netlify.app"
Start-Process explorer.exe (Join-Path $PSScriptRoot 'build')
