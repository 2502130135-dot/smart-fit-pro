# Smart Fit Pro - configuración inicial (Windows / PowerShell)
# Ejecuta desde la carpeta del proyecto:  .\setup.ps1

Write-Host "1) Generando carpetas de plataforma (no sobrescribe los archivos existentes)..." -ForegroundColor Yellow
flutter create --org com.upfim --project-name smart_fit_pro --platforms android .

Write-Host "2) Ajustando minSdk a 24 (requerido por local_auth)..." -ForegroundColor Yellow
$gradle = "android/app/build.gradle.kts"
if (Test-Path $gradle) {
    (Get-Content $gradle) -replace 'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 24' | Set-Content $gradle
} else {
    $gradle = "android/app/build.gradle"
    (Get-Content $gradle) -replace 'minSdkVersion\s+flutter\.minSdkVersion', 'minSdkVersion 24' -replace 'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 24' | Set-Content $gradle
}

Write-Host "3) Descargando dependencias..." -ForegroundColor Yellow
flutter pub get

Write-Host "Listo. Conecta tu teléfono y ejecuta: flutter run" -ForegroundColor Green
