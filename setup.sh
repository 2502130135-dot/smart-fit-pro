#!/usr/bin/env bash
# Smart Fit Pro - configuración inicial (macOS / Linux)
# Ejecuta desde la carpeta del proyecto:  bash setup.sh
set -e

echo "1) Generando carpetas de plataforma (no sobrescribe los archivos existentes)..."
flutter create --org com.upfim --project-name smart_fit_pro --platforms android .

echo "2) Ajustando minSdk a 24 (requerido por local_auth)..."
if [ -f android/app/build.gradle.kts ]; then
  sed -i.bak -E 's/minSdk *= *flutter\.minSdkVersion/minSdk = 24/' android/app/build.gradle.kts
else
  sed -i.bak -E 's/minSdkVersion +flutter\.minSdkVersion/minSdkVersion 24/; s/minSdk *= *flutter\.minSdkVersion/minSdk = 24/' android/app/build.gradle
fi

echo "3) Descargando dependencias..."
flutter pub get

echo "Listo. Conecta tu teléfono y ejecuta: flutter run"
