param(
  [string]$Version = "1.0.0"
)

$ErrorActionPreference = "Stop"
$Root = Resolve-Path (Join-Path $PSScriptRoot "..")
$DistDir = Join-Path $Root "dist"
$FfmpegOutDir = Join-Path $DistDir "ffmpeg"
New-Item -ItemType Directory -Force -Path $FfmpegOutDir | Out-Null

Write-Host "=== CutFlow Studio Windows Release Builder (v$Version) ===" -ForegroundColor Cyan

# 1. Garantir ffmpeg.exe embutido a partir de server/node_modules/ffmpeg-static
$FfmpegSrc = Join-Path $Root "server\node_modules\ffmpeg-static\ffmpeg.exe"
if (-not (Test-Path $FfmpegSrc)) {
  Write-Host "Instalando ffmpeg-static no backend..." -ForegroundColor Yellow
  npm install --prefix (Join-Path $Root "server")
}
Copy-Item -Path $FfmpegSrc -Destination (Join-Path $FfmpegOutDir "ffmpeg.exe") -Force
Write-Host "[OK] ffmpeg.exe preparado em $FfmpegOutDir" -ForegroundColor Green

# 2. Compilar Flutter Windows Release (usando unidade virtual ASCII se o caminho tiver acentos)
$env:NO_PROXY = "localhost,127.0.0.1"
$NeedsSubst = ($Root.Path -match "[^\x00-\x7F]")
$BuildRoot = $Root.Path
if ($NeedsSubst) {
  Write-Host "Mapeando pasta temporaria Z: (sem acentos) para evitar bug do shader compiler..." -ForegroundColor Yellow
  subst Z: /D 2>$null
  subst Z: "$($Root.Path)"
  $BuildRoot = "Z:"
}

try {
  Push-Location (Join-Path $BuildRoot "app")
  flutter build windows --release --build-name=$Version
  if ($LASTEXITCODE -ne 0) {
    Pop-Location
    throw "flutter build windows falhou (codigo $LASTEXITCODE)."
  }
  Pop-Location
} finally {
  if ($NeedsSubst) {
    subst Z: /D 2>$null
  }
}

# 3. Copiar ffmpeg.exe tambem ao lado do cutflow.exe para testes locais
$ReleaseBin = Join-Path $Root "app\build\windows\x64\runner\Release\bin"
New-Item -ItemType Directory -Force -Path $ReleaseBin | Out-Null
Copy-Item -Path (Join-Path $FfmpegOutDir "ffmpeg.exe") -Destination (Join-Path $ReleaseBin "ffmpeg.exe") -Force
Write-Host "[OK] Executavel gerado em app\build\windows\x64\runner\Release\cutflow.exe" -ForegroundColor Green

# 4. Gerar instalador .exe com Inno Setup (se instalado)
$Iscc = @(
  "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
  "$env:ProgramFiles\Inno Setup 6\ISCC.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1

if ($Iscc) {
  & $Iscc "/DMyAppVersion=$Version" (Join-Path $Root "installer\cutflow_windows.iss")
  Write-Host "[OK] Instalador criado em dist\CutFlowStudio-Setup-$Version.exe" -ForegroundColor Green
} else {
  Write-Host "[AVISO] Inno Setup 6 nao encontrado. Instale em https://jrsoftware.org/isdl.php para gerar o Setup.exe." -ForegroundColor Yellow
}
