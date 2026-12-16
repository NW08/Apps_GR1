# Crash SOS - Detección Multi-Sensor y Alerta SOS (Flutter) || `SEMANA 11 - CLASE 21 (10|12|2026)`

### Ganchala Eduardo & Ortiz Josué

**Crash SOS** es una aplicación móvil multi-sensor en **Flutter** y **Dart** orientada a la detección temprana de impactos o caídas severas, alerta SOS con cuenta regresiva nativa, ficha médica ICE cifrada y consulta de centros de salud cercanos vía **OpenStreetMap**.

> **Ubicación del código fuente:** El código de `Clase_21` vive en **`Clase_20`** ([`../Clase_20/FT_projects/crash_sos/`](../Clase_20/FT_projects/crash_sos/)) para mantener una única integración `git subtree` con [`Eduxrd-o/Flutter_proyects`](https://github.com/Eduxrd-o/Flutter_proyects). La documentación técnica completa (rúbrica) está en el [README maestro de `crash_sos`](../Clase_20/FT_projects/crash_sos/README.md).

### Entregables

| Entregable | Enlace / Estado |
| --- | --- |
| **Documentación Técnica (Rúbrica)** | [README maestro de `crash_sos`](../Clase_20/FT_projects/crash_sos/README.md) |
| **APK Release (Android)** | [`app-release.apk`](../Clase_20/FT_projects/crash_sos/app-release.apk) (51.1 MB) · [GitHub Release (`crash-sos-v1.0.0`)](https://github.com/Eduxrd-o/Flutter_proyects/releases/tag/crash-sos-v1.0.0) |
| **Video Demostrativo** | Pendiente de enlace YouTube (3–5 min) |
| **Repositorio Compartido** | [`Eduxrd-o/Flutter_proyects`](https://github.com/Eduxrd-o/Flutter_proyects) (acceso habilitado para `jzaldumbide@gmail.com`) |

---

## Contexto del Proyecto

- **Detección multi-sensor:** Acelerómetro y giroscopio (~20 Hz) con GPS, ventana anti-falsos positivos y 3 perfiles de sensibilidad.
- **Alerta nativa y guardrail:** Cuenta regresiva con alarma `STREAM_ALARM`, vibración SOS (`MethodChannel`) y protección anti-911 en simulacros.
- **Despacho SOS y salud cercana:** Ficha ICE, envío asistido por SMS/WhatsApp/llamada y centros de salud a 5 km vía OpenStreetMap.
- **Privacidad local:** Perfil ICE, contactos e historial cifrados en el dispositivo con Android Keystore (`allowBackup="false"`).

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

| Herramienta | Versión recomendada |
| --- | --- |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | `>= 3.47.0` |
| [Dart SDK](https://dart.dev/get-dart) | `^3.14.0` (incluido con Flutter) |
| [Android Studio](https://developer.android.com/studio) | Android SDK (`minSdk 23+`), JDK 17 y `adb` |
| [Visual Studio Code](https://code.visualstudio.com/) | Extensiones de Flutter y Dart |

### Pasos

1. **Clona el repositorio e ingresa al proyecto**

```bash
git clone https://github.com/NW08/Apps_GR1.git
cd Apps_GR1/src/Semana_11/Clase_20/FT_projects/crash_sos
```

> **Nota:** `crash_sos` se sincroniza como parte del subtree `FT_projects` desde [`Eduxrd-o/Flutter_proyects`](https://github.com/Eduxrd-o/Flutter_proyects):
>
> ```bash
> git remote add ft_projects https://github.com/Eduxrd-o/Flutter_proyects.git   # solo la primera vez
> git subtree pull --prefix=src/Semana_11/Clase_20/FT_projects ft_projects main --squash
> git subtree push --prefix=src/Semana_11/Clase_20/FT_projects ft_projects main
> ```

2. **Instala dependencias y ejecuta en Android físico**

```bash
flutter pub get
flutter run
```

3. **Instala o compila el APK Release**

El APK release compilado se encuentra en [`app-release.apk`](../Clase_20/FT_projects/crash_sos/app-release.apk):

```bash
adb install -r app-release.apk
# O recompilar desde cero:
flutter build apk --release
```

---

## Vista General del Proyecto

| Componente / Archivo | Responsabilidad |
| --- | --- |
| `../Clase_20/FT_projects/crash_sos/lib/main.dart` | Punto de entrada, inyección de servicios y `MultiProvider`. |
| `../Clase_20/FT_projects/crash_sos/lib/core/` | Configuración, errores tipados, tema Material 3 y utilidades. |
| `../Clase_20/FT_projects/crash_sos/lib/models/` | Modelos inmutables de sensores, perfil ICE, hospitales e incidentes. |
| `../Clase_20/FT_projects/crash_sos/lib/domain/` | Motor determinista v2, guardrail anti-911 y constructor SOS. |
| `../Clase_20/FT_projects/crash_sos/lib/services/` | Sensores, GPS, Overpass/Nominatim, despacho SOS, alerta nativa y cifrado. |
| `../Clase_20/FT_projects/crash_sos/lib/controllers/` | Controladores `Provider` de monitoreo, hospitales, historial y perfil. |
| `../Clase_20/FT_projects/crash_sos/lib/ui/` | `HomeShell`, 5 pantallas principales y widgets reutilizables. |
| `../Clase_20/FT_projects/crash_sos/android/` | Manifiesto Android (`minSdk 23+`) y `MethodChannel` en `MainActivity.kt`. |
| `../Clase_20/FT_projects/crash_sos/test/` | Suite de 15 archivos / 121 pruebas unitarias y de widgets. |
| `../Clase_20/FT_projects/crash_sos/README.md` | Documentación técnica completa (13 secciones según rúbrica). |
| `../Clase_20/FT_projects/crash_sos/app-release.apk` | APK release compilado (51.1 MB) validado en dispositivo físico. |
| `../Clase_20/FT_projects/crash_sos/docs/evidencias/` | Capturas reales de la aplicación en dispositivo físico. |

---

## Calidad de Código y Pruebas

Validado con `flutter_lints` (`^6.0.0`): **0 issues** en análisis estático y **121/121** pruebas aprobadas:

```bash
flutter analyze
dart format .
flutter test
```

---

## Autores

- **Ganchala Eduardo** · EPN · Periodo 2026B
- **Ortiz Josué** · EPN · Periodo 2026B
