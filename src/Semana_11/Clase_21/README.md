# Crash SOS - Propuesta Multi-Sensor (Flutter) || `SEMANA 11 - CLASE 21 (10|12|2026)`

### Ganchala Eduardo & Ortiz Josué

**Crash SOS** corresponde a la etapa inicial y propuesta preliminar de una aplicación móvil multi-sensor en **Flutter** y **Dart** orientada a la detección temprana de impactos, accidentes de tránsito o caídas severas, combinando sensores inerciales del dispositivo con una cuenta regresiva anti-falsos positivos y alertas de emergencia con geolocalización.

> **Ubicación del código fuente:** El código de esta clase (`Clase_21`) vive en **`Clase_20`** ([`../Clase_20/FT_projects/crash_sos/`](../Clase_20/FT_projects/crash_sos/)) para mantener una única integración `git subtree` con el repositorio compartido [`Eduxrd-o/Flutter_proyects`](https://github.com/Eduxrd-o/Flutter_proyects). La documentación técnica del proyecto está en el [README de `crash_sos`](../Clase_20/FT_projects/crash_sos/README.md).

---

## Problema y Propuesta Preliminar

Ante un accidente de tránsito (automóvil, motocicleta o bicicleta) o una caída severa, la persona afectada puede quedar incapacitada para desbloquear el teléfono y pedir ayuda manualmente. La propuesta base plantea:

- **Detección multi-sensor de impactos:** Monitoreo en tiempo real de **acelerómetro** y **giroscopio** para detectar picos bruscos de aceleración/desaceleración y cambios abruptos de orientación.
- **Cuenta regresiva y control de falsos positivos:** Alarma sonora, visual y háptica con ventana de cancelación antes de disparar la alerta.
- **Alerta SOS con geolocalización:** Envío automático de aviso de emergencia a contactos registrados con las coordenadas del incidente si la cuenta regresiva no se cancela.
- **Configuración y botón SOS manual:** Gestión de contactos de emergencia, ajuste de sensibilidad y activación manual inmediata.

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

Antes de empezar, asegúrate de contar con el entorno base:

| Herramienta                                                 | Versión recomendada                                                                         |
| ----------------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | `>= 3.47.0` (según `pubspec.lock`)                                                          |
| [Dart SDK](https://dart.dev/get-dart)                       | `^3.14.0` (`>=3.14.0 <4.0.0` en `pubspec.yaml`, incluido con Flutter)                       |
| [Android Studio](https://developer.android.com/studio)      | Para compilación y ejecución nativa en Android                                              |
| [Visual Studio Code](https://code.visualstudio.com/)        | Editor recomendado (con extensiones de Flutter y Dart)                                      |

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

3. **Ejecuta la aplicación en el navegador (Web) o en Android**

```bash
# Web
flutter run -d chrome

# Android (la carpeta android/ ya está versionada en el subtree)
flutter run
```

---

## Vista General del Proyecto

| Componente / Archivo                                                | Responsabilidad                                                                                                                                    |
| ------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| `../Clase_20/FT_projects/crash_sos/lib/main.dart`                   | Punto de entrada base de la plantilla Flutter (`MyApp`, `MyHomePage`) sobre la cual se implementará la detección multi-sensor y el flujo SOS.      |
| `../Clase_20/FT_projects/crash_sos/pubspec.yaml`                    | Metadatos del paquete `crash_sos` (`v1.0.0+1`), SDK Dart `^3.14.0` y dependencias iniciales (`flutter`, `material_ui`, `cupertino_icons`, `flutter_lints`). |
| `../Clase_20/FT_projects/crash_sos/analysis_options.yaml`           | Reglas de análisis estático basadas en `flutter_lints`.                                                                                            |
| `../Clase_20/FT_projects/crash_sos/test/widget_test.dart`           | Prueba de widget inicial de la plantilla base de Flutter.                                                                                          |
| `../Clase_20/FT_projects/crash_sos/android/` y `web/`               | Configuración base multiplataforma (Android con Kotlin/Gradle KTS y Web).                                                                          |
| `../Clase_20/FT_projects/crash_sos/README.md`                       | Documento de planteamiento del problema, integrantes y propuesta preliminar de Crash SOS.                                                          |

---

## Calidad de Código y Pruebas

El proyecto utiliza `flutter_lints` (`^6.0.0`), el formateador oficial de Dart y pruebas de widgets con `flutter_test`:

```bash
# Ejecutar verificación de linter y tipos
flutter analyze

# Formatear el código Dart
dart format .

# Ejecutar las pruebas automatizadas
flutter test
```

---

## Autores

Desarrollado por:

- **Ganchala Eduardo** · EPN · Periodo 2026B
- **Ortiz Josué** · EPN · Periodo 2026B
