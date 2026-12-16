# Crash SOS - Detección Multi-Sensor y Alerta SOS (Flutter) || `SEMANA 11 - CLASE 21 (10|12|2026)`

### Ganchala Eduardo & Ortiz Josué

**Crash SOS** es una aplicación móvil multi-sensor desarrollada en **Flutter** y **Dart** orientada a la detección temprana de impactos, accidentes de tránsito o caídas severas. Combina sensores inerciales del dispositivo (**acelerómetro** y **giroscopio** a 20 Hz) con **GPS**, un motor determinista con ventana post-impacto anti-falsos positivos, cuenta regresiva con alarma y vibración nativas, guardrail anti-911 para simulacros seguros, ficha médica ICE cifrada y consulta de centros de salud cercanos mediante **OpenStreetMap**.

> **Ubicación del código fuente:** El código de esta clase (`Clase_21`) vive en **`Clase_20`** ([`../Clase_20/FT_projects/crash_sos/`](../Clase_20/FT_projects/crash_sos/)) para mantener una única integración `git subtree` con el repositorio compartido [`Eduxrd-o/Flutter_proyects`](https://github.com/Eduxrd-o/Flutter_proyects). La documentación técnica completa evaluable (13 secciones según rúbrica) se encuentra en el [README maestro de `crash_sos`](../Clase_20/FT_projects/crash_sos/README.md).

### Entregables

| Entregable | Enlace / Estado |
| --- | --- |
| **Documentación Técnica Completa (Rúbrica)** | [README maestro de `crash_sos`](../Clase_20/FT_projects/crash_sos/README.md) |
| **APK Release (Android)** | [`app-release.apk`](../Clase_20/FT_projects/crash_sos/app-release.apk) (51.1 MB) · [GitHub Releases](https://github.com/Eduxrd-o/Flutter_proyects/releases) |
| **Video Demostrativo (3–5 min)** | Pendiente de enlace YouTube (3–5 min) |
| **Repositorio Compartido** | [`Eduxrd-o/Flutter_proyects` (`crash_sos/`)](https://github.com/Eduxrd-o/Flutter_proyects) (acceso habilitado para `jzaldumbide@gmail.com`) |

---

## Resumen de la Solución Implementada

Ante un accidente de tránsito o una caída severa, la persona afectada puede quedar incapacitada para desbloquear el teléfono y pedir ayuda manualmente. **Crash SOS** aborda el problema con:

- **Motor multi-sensor determinista v2:** Monitoreo en tiempo real (~20 Hz) con pre-buffer de caída libre/postura (1,5 s), ventana post-impacto anti-falsos positivos (2,5 s), puntuación explicable (`0–100`), 3 perfiles de sensibilidad persistentes (`Caída personal`, `Bici / Moto`, `Automóvil`), watchdog de 3 s y reponderación adaptativa cuando el teléfono carece de giroscopio.
- **Cuenta regresiva con alerta nativa y guardrail anti-911:** Overlay a pantalla completa con alarma audible en canal `STREAM_ALARM`, vibración patrón SOS y `FLAG_KEEP_SCREEN_ON` vía `MethodChannel` en Kotlin (`MainActivity.kt`), botón de cancelación visible sin scroll y guardrail (`EmergencyDispatchGuard`) que restringe los simulacros a modo dry-run y limita los números `911/112/123/999` a marcación asistida (`ACTION_DIAL`).
- **Ficha Médica ICE y despacho SOS asistido:** Tarjeta ICE compacta para socorristas, vista previa + botón **Copiar mensaje SOS**, y despacho asistido por **SMS** (`%20`), **WhatsApp** (`wa.me`) y **llamada** con coordenadas GPS, dirección resuelta y hospital más cercano.
- **Centros de salud cercanos (OpenStreetMap):** Consulta de hospitales, clínicas y consultorios en 5 km vía **Overpass API** (con servidor espejo `overpass.private.coffee` y respaldo automático vía Nominatim Search) y geocodificación inversa con **Nominatim** (UTF-8 explícito, manejo HTTP 429 y caché TTL 60 s).
- **Privacidad y cifrado local:** Perfil médico, contactos SOS e historial de incidentes (hasta 50 eventos) cifrados en el dispositivo mediante `EncryptedSharedPreferences` / **Android Keystore**, con `allowBackup="false"` y `usesCleartextTraffic="false"`.

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

Antes de empezar, asegúrate de contar con el entorno base:

| Herramienta | Versión recomendada |
| --- | --- |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | `>= 3.47.0` (según `pubspec.lock`) |
| [Dart SDK](https://dart.dev/get-dart) | `^3.14.0` (`>=3.14.0 <4.0.0` en `pubspec.yaml`, incluido con Flutter) |
| [Android Studio](https://developer.android.com/studio) | Android SDK (`minSdk 23+`), JDK 17 y `adb` para compilación nativa |
| [Visual Studio Code](https://code.visualstudio.com/) | Editor recomendado (con extensiones de Flutter y Dart) |

---

### Pasos

1. **Clona el repositorio y navega al directorio del proyecto**

```bash
git clone https://github.com/NW08/Apps_GR1.git
cd Apps_GR1/src/Semana_11/Clase_20/FT_projects/crash_sos
```

_(o `cd src/Semana_11/Clase_20/FT_projects/crash_sos` si ya estás dentro del repositorio)_

> **Nota:** `crash_sos` se sincroniza como parte del subtree `FT_projects` desde [`Eduxrd-o/Flutter_proyects`](https://github.com/Eduxrd-o/Flutter_proyects):
>
> ```bash
> git remote add ft_projects https://github.com/Eduxrd-o/Flutter_proyects.git   # solo la primera vez
> git subtree pull --prefix=src/Semana_11/Clase_20/FT_projects ft_projects main --squash
> git subtree push --prefix=src/Semana_11/Clase_20/FT_projects ft_projects main
> ```

2. **Instala las dependencias**

```bash
flutter pub get
```

3. **Ejecuta la aplicación en un dispositivo Android físico**

```bash
flutter devices
flutter run
```

4. **Instala el APK de Release (o compílalo desde cero) vía ADB**

El APK release compilado se encuentra en [`../Clase_20/FT_projects/crash_sos/app-release.apk`](../Clase_20/FT_projects/crash_sos/app-release.apk):

```bash
# Instalar el APK release compilado (desde crash_sos/)
adb install -r app-release.apk

# O recompilar el APK desde cero
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

---

## Vista General del Proyecto

| Componente / Archivo | Responsabilidad |
| --- | --- |
| `../Clase_20/FT_projects/crash_sos/lib/main.dart` | Punto de entrada de la app, inyección de servicios y `MultiProvider` con los 4 controladores reactivos. |
| `../Clase_20/FT_projects/crash_sos/lib/core/` | Configuración (`app_config.dart` con `--dart-define`), jerarquía de errores (`app_failure.dart`), tema Material 3 (`app_theme.dart`), utilidades geográficas y validadores. |
| `../Clase_20/FT_projects/crash_sos/lib/models/` | Modelos inmutables: `CrashAssessment` (con `CrashScoreBreakdown`), `EmergencyProfile`, `HealthFacility`, `IncidentRecord`, `LocationSnapshot`, `SensitivityProfile` y `SensorSample`. |
| `../Clase_20/FT_projects/crash_sos/lib/domain/` | Reglas de negocio puras: `CrashDetectionEngine` (motor v2), `EmergencyDispatchGuard` (anti-911 / simulacro) y `SosMessageBuilder`. |
| `../Clase_20/FT_projects/crash_sos/lib/services/` | Servicios de sensores (`DeviceSensorService` con watchdog 3 s), GPS, Nominatim, Overpass (failover `overpass.private.coffee` + fallback Nominatim Search + caché 60 s), `UrlLauncherSosDispatchService`, `DeviceAlertFeedbackService` y almacenamiento cifrado (`FlutterSecureProfileStorage`, `SecureHistoryStorage`). |
| `../Clase_20/FT_projects/crash_sos/lib/controllers/` | Controladores `Provider`: `MonitorController`, `NearbyHealthController`, `HistoryController` y `ProfileController`. |
| `../Clase_20/FT_projects/crash_sos/lib/ui/` | `HomeShell`, 5 pantallas (`MonitorScreen`, `SosCountdownScreen`, `NearbyHospitalsScreen`, `HistoryScreen`, `ProfileScreen`) y widgets reutilizables (`GForceGauge`, `SeverityBadge`, `StateFeedbackView`). |
| `../Clase_20/FT_projects/crash_sos/android/` | Configuración nativa Android (`ec.edu.epn.crash_sos`, `minSdk >= 23`, ajustes de seguridad en `AndroidManifest.xml`) y puente `MethodChannel` en `MainActivity.kt` (alarma `STREAM_ALARM`, vibración SOS y `FLAG_KEEP_SCREEN_ON`). |
| `../Clase_20/FT_projects/crash_sos/test/` | Suite de **15 archivos / 121 pruebas** unitarias y de widgets cubriendo dominio, servicios, controladores, flujos SOS, manejo de errores y layout 360 dp. |
| `../Clase_20/FT_projects/crash_sos/pubspec.yaml` | Metadatos (`v1.0.0+1`), SDK Dart `^3.14.0` y dependencias (`material_ui`, `provider`, `sensors_plus`, `geolocator`, `http`, `url_launcher`, `flutter_secure_storage`, `shared_preferences`, `intl`). |
| `../Clase_20/FT_projects/crash_sos/README.md` | Documentación maestra completa con las 13 secciones de la rúbrica, diagrama Mermaid, decisiones técnicas, uso responsable de IA y plan de pruebas. |
| `../Clase_20/FT_projects/crash_sos/app-release.apk` | APK release compilado (51.1 MB) y validado en Redmi Note 12 (Android 15). |
| `../Clase_20/FT_projects/crash_sos/docs/evidencias/` | 8 capturas reales de la aplicación en dispositivo físico. |

---

## Calidad de Código y Pruebas

El proyecto utiliza `flutter_lints` (`^6.0.0`), el formateador oficial de Dart y una suite automatizada de **121 pruebas** (`flutter analyze`: **0 issues**, `flutter test`: **121/121 passing**):

```bash
# Ejecutar verificación de linter y tipos (0 issues)
flutter analyze

# Formatear el código Dart
dart format .

# Ejecutar las 121 pruebas unitarias y de widgets
flutter test
```

---

## Autores

Desarrollado por:

- **Ganchala Eduardo** · EPN · Periodo 2026B
- **Ortiz Josué** · EPN · Periodo 2026B
