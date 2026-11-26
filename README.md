# 🏋️ Smart Fit Pro v2 — Fitness App con Sensores + GPS (Flutter · Android)

Proyecto integrador · Parcial 3 · **Desarrollo de Aplicaciones Móviles** · UPFIM · 4TIG1

App de fitness que integra en tiempo real **5 componentes de hardware**: huella dactilar,
podómetro, acelerómetro, giroscopio y GPS con mapa interactivo. Tiene permisos en tiempo de
ejecución, optimización de batería y un historial local en SQLite.

---


## ✨ Novedades de la versión 2

| Función | Archivos | Detalle |
|---|---|---|
| ❄️ **Nieve que reacciona al acelerómetro** | `ui/widgets/snow_overlay.dart` | Cae según la gravedad real: inclinas el teléfono y se desliza; lo agitas y los copos salen volando. Se apaga sola en segundo plano. |
| 🎨 **Temas de color** | `core/theme/app_theme.dart`, `controllers/settings_controller.dart`, `ui/screens/appearance_screen.dart` | Naranja navideño, Morado, Rosa, Verde y Azul. El cambio es instantáneo y se guarda. |
| 🔥 **Gráfica de calorías** | `domain/stats_calculator.dart`, `ui/widgets/stat_bar_chart.dart`, `ui/screens/stats_screen.dart` | Semana, mes o año; también pasos, km y minutos; comparación con el período anterior. |
| ⚖️ **IMC y peso** | `controllers/profile_controller.dart`, `ui/screens/weight_bmi_screen.dart` | Calculadora de IMC con indicador de color (OMS), rango saludable, meta de peso con % de avance y gráfica. |
| 🎯 **Objetivos** | `ui/screens/goals_screen.dart` | Pasos por día, km por semana y kcal por día. |
| 🏆 **Retos y medallas** | `data/models/challenge.dart`, `controllers/challenge_controller.dart`, `ui/screens/challenges_screen.dart` | 7 retos (Navideño 25 km, 1 mes 30 km, 50,000 pasos…). El progreso se calcula solo con tus entrenamientos y al completarlos ganas medallas. |
| 🚴 **Bici y montaña** | `data/models/activity_type.dart` | Caminata, Running, Bicicleta y Montaña, con calorías (MET) y zancada propias. En bici las calorías dependen de la velocidad GPS. |
| 📱 **Widget en la pantalla de inicio** | `services/home_widget_service.dart`, `android/.../SmartFitWidgetProvider.kt`, `res/layout/smart_fit_widget.xml` | Muestra pasos de hoy, % de la meta, kcal y km. |
| 🔒 **Contraseña más segura** | `domain/password_policy.dart`, `data/repositories/auth_repository.dart` | PBKDF2-SHA256 con 15,000 iteraciones y sal única, 8 reglas (OWASP), medidor de fuerza, bloqueo de 60 s tras 5 intentos fallidos y migración automática de hashes antiguos. |
| 📤 **Comparte tus logros** | `ui/screens/share_achievement_screen.dart`, `services/share_service.dart` | Tarjeta tipo póster con la silueta de tu ruta, exportada como imagen para WhatsApp o Instagram. |

### Actualizar desde la versión 1
1. Descomprime este zip y **copia encima** de tu proyecto, reemplazando: `lib/`, `test/`, `assets/`,
   `pubspec.yaml` y `android/app/src/main/` (trae el widget y el manifest actualizado).
2. En la terminal de Android Studio: `flutter pub get`
3. Desinstala la app vieja del teléfono **solo si** algo falla. Normalmente no hace falta: la base de
   datos se migra sola de la v1 a la v2 sin perder tu historial.
4. ▶ Run.

> Para agregar el widget: mantén presionada la pantalla de inicio → **Widgets** → **Smart Fit Pro**.

---

## 1. Instalación (5 minutos)

**Requisitos:** Flutter 3.32 o superior (Dart ≥ 3.6), Android Studio con SDK 35 o superior, y un
**teléfono Android físico** con huella registrada. Para la defensa recomiendo el teléfono físico;
el emulador sirve para pruebas (ver sección 5).

```bash
# 1. Descomprime el zip y entra a la carpeta
cd smart_fit_pro

# 2. Windows (PowerShell)
.\setup.ps1
#    macOS / Linux
bash setup.sh

# 3. Ejecuta
flutter run
```

El script hace esto (si prefieres hacerlo a mano):
1. `flutter create --org com.upfim --project-name smart_fit_pro --platforms android .`
   genera Gradle y las carpetas faltantes. **No sobrescribe** el `AndroidManifest.xml` ni el
   `MainActivity.kt` que ya vienen configurados.
2. En `android/app/build.gradle.kts` cambia `minSdk = flutter.minSdkVersion` por **`minSdk = 24`**
   (lo exige `local_auth`).
3. `flutter pub get`

> ⚠️ Si ya tenías un proyecto creado con otro nombre de paquete, copia `lib/`, `assets/`, `test/`
> y `pubspec.yaml`. Luego copia los permisos del `AndroidManifest.xml` y haz que tu `MainActivity`
> extienda **`FlutterFragmentActivity`** (sin esto la huella no funciona).

---

## 2. Arquitectura por capas

```
lib/
├── main.dart                     # Inyección de dependencias (Provider)
├── core/                         # Tema (negro/naranja navideño) y formateadores
├── data/
│   ├── db/app_database.dart      # SQLite: users, workouts, route_points
│   ├── models/                   # AppUser, Workout, Intensity
│   └── repositories/             # AuthRepository (SHA-256 + sal), WorkoutRepository
├── services/
│   ├── biometric_service.dart    # Sensor 1 · Huella (local_auth)
│   ├── permission_service.dart   # Permisos en tiempo de ejecución + diálogos
│   └── sensors/
│       ├── managed_stream.dart   # Listener con start/stop + fallback si el sensor no existe
│       └── sensor_hub.dart       # Podómetro, acelerómetro, giroscopio y GPS
├── domain/
│   ├── motion_processor.dart     # Acelerómetro: gravedad, RMS, intensidad, zancadas
│   └── orientation_processor.dart# Giroscopio: filtro complementario, giros
├── controllers/
│   ├── auth_controller.dart      # Login, registro, huella, recuperar contraseña
│   └── workout_controller.dart   # Sesión de entrenamiento + ciclo de vida (batería)
└── ui/
    ├── screens/                  # Login, Registro, Permisos, Entrenar, Mapa, Sensores, Historial, Detalle
    └── widgets/                  # Componentes del diseño (campos, botones, layout navideño, gráficas)
```

El patrón es **MVC/MVVM con Provider**. Las pantallas no tocan sensores ni la base de datos
directamente: lo hacen a través de los controladores, que usan servicios y repositorios.

---

## 3. Cómo cumple cada punto de la lista de cotejo

| # | Criterio | Dónde está | Qué demostrar |
|---|----------|------------|---------------|
| 1 | **Huella dactilar** (1 pt) | `biometric_service.dart`, `auth_controller.dart`, `login_screen.dart` | Botón *Huella dactilar* → BiometricPrompt del sistema → alerta verde **"¡Acceso concedido!"** o roja **"Acceso denegado"** (dedo incorrecto, cancelación, bloqueo por intentos). La huella se vincula al registrarse eligiendo *Huella dactilar*. |
| 2 | **Podómetro** (2 pts) | `sensor_hub.dart` (`Pedometer.stepCountStream`), `workout_controller.dart` (`_onSteps`) | Anillo de pasos acumulados en el dashboard, distancia estimada (pasos × 0.75 m) y meta de 5,000 pasos. Usa la línea base del contador, así que no se pierden pasos al pausar o al ir a segundo plano. |
| 4 | **Acelerómetro** (2 pts) | `motion_processor.dart` | Valores X/Y/Z en vivo, RMS de 2 s y clasificación **Descanso / Caminata / Trote**, más zancadas/min y gráfica en la pestaña *Sensores*. Si no hay podómetro, el acelerómetro cuenta los pasos (respaldo). |
| — | **Giroscopio** (RF-04) | `orientation_processor.dart` | ωX/ωY/ωZ en rad/s, orientación (Vertical/Horizontal/Inclinado) con **filtro complementario**, ícono de teléfono que rota en vivo y contador de giros. |
| 5 | **GPS y mapeo** (2 pts) | `sensor_hub.dart`, `map_screen.dart`, `route_map.dart` | Pestaña *Mapa*: latitud y longitud en tiempo real, ruta naranja sobre OpenStreetMap, velocidad, ritmo y distancia. Se filtran lecturas imprecisas (>30 m) y saltos irreales. |
| 6 | **Permisos** (1 pt) | `permission_service.dart`, `permissions_screen.dart` | Diálogo propio que explica el permiso → diálogo del sistema → si se deniega para siempre, opción de **Abrir ajustes**. Pantalla de permisos con estado Concedido/Pendiente/Bloqueado. |
| 8 | **UI/UX y dashboard** (1 pt) | `ui/` | Diseño del boceto (logo navideño, campos oscuros, botones naranjas). Dashboard con métricas en vivo, gráficas con `fl_chart` y repintado limitado a 10 por segundo. |
| 9 | **Optimización y código** (1 pt) | `workout_controller.dart` → `_syncStreams()` y `didChangeAppLifecycleState` | Ver sección 4. |
| RF-06 | **Persistencia** | `app_database.dart`, `workout_repository.dart`, `history_screen.dart` | Historial con fecha, duración, pasos, distancia, kcal y **ruta** (tabla `route_points`). Incluye estadísticas acumuladas, gráfica de barras, detalle con mapa y borrado deslizando. |
| RNF-04 | **Robustez** | `managed_stream.dart` | Si falta un sensor, se muestra **N/D** y la app sigue funcionando. Sin GPS, la distancia se calcula por pasos. Sin podómetro, se usa el acelerómetro. |

---

## 4. Optimización de batería (para explicarlo en la defensa)

1. **Un solo punto de control:** `WorkoutController._syncStreams()` decide qué listeners deben
   estar encendidos según el estado de la sesión, la pantalla visible y si la app está en primer plano.
2. **Segundo plano:** `didChangeAppLifecycleState(paused)` cancela **todas** las suscripciones
   (podómetro, acelerómetro, giroscopio y GPS) y el timer. En `resumed` se reanudan.
3. **Cambio de pantalla:** las pestañas *Entrenar* y *Sensores* piden la vista previa en `initState`
   y la liberan en `dispose`. El `HomeShell` no usa `IndexedStack` a propósito, para que la pantalla
   anterior se destruya.
4. **GPS solo durante el entrenamiento.** El mapa sin sesión usa una lectura única
   (`getCurrentPosition`) en vez de un stream, con `distanceFilter = 3 m` e intervalo de 2 s.
5. **Frecuencia baja:** se usa `SensorInterval.uiInterval` (~15 Hz) en lugar de `fastest`.
6. **Prueba visible:** el chip **"N sensores activos"** del dashboard y la consola
   (`[Batería] Listener GPS LIBERADO`) muestran cómo los listeners se encienden y se apagan.

---

## 5. Guion sugerido para la presentación (≈5 min)

1. **Registro:** crea un usuario, elige *Huella dactilar* y coloca el dedo → "¡Cuenta creada!".
2. **Permisos:** muestra la pantalla de permisos y concede *Actividad física* y *Ubicación*
   (se ve el diálogo explicativo antes del diálogo del sistema).
3. **Cierra sesión → Huella dactilar:** primero con un dedo no registrado (**alerta roja**) y luego
   con el correcto (**alerta verde**).
4. **Entrenar → Iniciar:** camina por el salón. Se ve cómo suben los pasos, la intensidad pasa de
   Descanso a Caminata y, al trotar, a Trote. Gira el teléfono para que cambie la orientación y suba
   el contador de giros.
5. **Mapa** (de preferencia en el patio): coordenadas en vivo y ruta trazada.
6. **Batería:** señala el chip *"4 sensores activos"*, manda la app al inicio del teléfono, regresa y
   muestra en la consola los mensajes `LIBERADO` / `ACTIVADO`.
7. **Extras v2 (el "más de 10"):** inclina el teléfono para mover la nieve y agítalo para que vuele.
   Luego cambia el tema a Morado en *Perfil → Tema y nieve* y calcula tu IMC. Acepta el
   *Reto Navideño*, comparte un logro como imagen y muestra el widget en tu pantalla de inicio.
8. **Finalizar → Guardar:** se abre el resumen con el mapa. Ve a *Historial* para mostrar las
   estadísticas acumuladas y la gráfica.

### Probar en el emulador de Android
- **Huella:** *Extended controls (⋯) → Fingerprint → Touch sensor*. Antes registra una huella en los
  Ajustes del emulador.
- **Acelerómetro y giroscopio:** *Extended controls → Virtual sensors* (mueve el teléfono virtual).
- **GPS:** *Extended controls → Location → Routes* para reproducir una ruta.
- El podómetro casi nunca existe en el emulador. La app lo detecta y usa el acelerómetro como respaldo.

---

## 6. Pruebas
```bash
flutter test
```
Incluye pruebas unitarias de los procesadores de señales (detección de zancadas, intensidad,
inclinación y giros) y una prueba de widget.

## 7. Paquetes usados
`local_auth`, `pedometer`, `sensors_plus`, `geolocator`, `flutter_map` + `latlong2` (OpenStreetMap,
sin API key), `permission_handler`, `sqflite`, `shared_preferences`, `provider`, `fl_chart`,
`crypto`, `intl`, `url_launcher`, `home_widget` (widget de Android), `share_plus`, `cross_file` y
`path_provider` (compartir logros).
