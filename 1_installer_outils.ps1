# =====================================================================
#  ÉTAPE 1 - Installer les outils (Git, Node.js, Android Studio, Flutter)
#  RDV NATURE ET BEAUTÉ
# =====================================================================
$ErrorActionPreference = 'Continue'
function Titre($t) { Write-Host ""; Write-Host "==== $t ====" -ForegroundColor Magenta }
function A-t-il($cmd) { return $null -ne (Get-Command $cmd -ErrorAction SilentlyContinue) }
function Rafraichir-Path {
  $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
}
function Ajouter-Path($dossier) {
  $u = [Environment]::GetEnvironmentVariable('Path','User')
  if ($u -notlike "*$dossier*") {
    [Environment]::SetEnvironmentVariable('Path', ($u.TrimEnd(';') + ';' + $dossier), 'User')
    Write-Host "  + $dossier ajouté au PATH" -ForegroundColor Green
  }
}
$opts = @('-e','--accept-source-agreements','--accept-package-agreements')

Titre "Vérification de winget"
if (-not (A-t-il winget)) {
  Write-Host "winget est absent. Installez 'Programme d'installation d'application' (App Installer) depuis le Microsoft Store, puis relancez ce script." -ForegroundColor Red
  exit 1
}

Titre "Git"
if (A-t-il git) { Write-Host "  déjà installé" } else { winget install --id Git.Git @opts }

Titre "Node.js (pour l'outil Firebase)"
if (A-t-il node) { Write-Host "  déjà installé" } else { winget install --id OpenJS.NodeJS.LTS @opts }

Titre "Android Studio (environ 1 Go à télécharger)"
if ((Test-Path "$env:ProgramFiles\Android\Android Studio") -or (Test-Path "$env:LOCALAPPDATA\Programs\Android Studio")) {
  Write-Host "  déjà installé"
} else { winget install --id Google.AndroidStudio @opts }

Rafraichir-Path

Titre "Flutter (version stable, dans C:\flutter)"
if (Test-Path 'C:\flutter\bin\flutter.bat') {
  Write-Host "  déjà présent"
} else {
  git clone https://github.com/flutter/flutter.git -b stable C:\flutter
}
Ajouter-Path 'C:\flutter\bin'
Ajouter-Path "$env:LOCALAPPDATA\Pub\Cache\bin"
Ajouter-Path "$env:APPDATA\npm"
Rafraichir-Path

Titre "Premier lancement de Flutter (quelques minutes)"
flutter --version
flutter config --no-analytics | Out-Null

Write-Host ""
Write-Host "=====================================================================" -ForegroundColor Yellow
Write-Host " IMPORTANT - à faire UNE fois à la main, puis lancer l'ÉTAPE 2 :" -ForegroundColor Yellow
Write-Host "  1. Ouvrez Android Studio (menu Démarrer) et suivez l'assistant :"
Write-Host "     Next > Standard > Next > Accept (toutes les licences) > Finish"
Write-Host "     (il télécharge le SDK Android, environ 2 Go)"
Write-Host "  2. Sur l'écran d'accueil : More Actions > SDK Manager > onglet SDK Tools"
Write-Host "     cochez 'Android SDK Command-line Tools (latest)' > Apply > OK"
Write-Host "  3. Fermez Android Studio, puis double-cliquez sur 2_PREPARER_ET_CONSTRUIRE.bat"
Write-Host "=====================================================================" -ForegroundColor Yellow
