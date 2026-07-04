# Build APK Laksana Teknik
# Jalankan: ./build_apk.ps1

Write-Host "== Laksana Teknik : Build APK ==" -ForegroundColor Green

$flutter = Get-Command flutter -ErrorAction SilentlyContinue
if (-not $flutter) {
    Write-Host "Flutter tidak ditemukan di PATH." -ForegroundColor Red
    Write-Host "Install dulu: https://docs.flutter.dev/get-started/install/windows"
    exit 1
}

Write-Host "1/2  flutter pub get ..." -ForegroundColor Cyan
flutter pub get
if ($LASTEXITCODE -ne 0) { Write-Host "pub get gagal" -ForegroundColor Red; exit 1 }

Write-Host "2/2  flutter build apk --release ..." -ForegroundColor Cyan
flutter build apk --release
if ($LASTEXITCODE -ne 0) { Write-Host "build gagal" -ForegroundColor Red; exit 1 }

$apk = "build/app/outputs/flutter-apk/app-release.apk"
if (Test-Path $apk) {
    $full = (Resolve-Path $apk).Path
    Write-Host "`nSelesai! APK ada di:" -ForegroundColor Green
    Write-Host "  $full" -ForegroundColor Yellow
} else {
    Write-Host "Build selesai tapi APK tidak ditemukan di lokasi standar." -ForegroundColor Yellow
}
