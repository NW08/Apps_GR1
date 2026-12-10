# Turismo - Primer Proyecto Flutter || `SEMANA 10 - CLASE 18 (02|12|2026)`

Aplicación móvil desarrollada con **Flutter**, **Dart** y **`material_ui`** como proyecto introductorio de la materia de Desarrollo de Aplicaciones Móviles. Implementa una interfaz declarativa basada en widgets `StatelessWidget` (`MyApp`, `TitleSection` y `TextSection`) que presenta el encabezado de **Cantones de la Provincia de Loja** y un listado de 10 cantones, además de dejar configurado el directorio `assets/images/` en `pubspec.yaml` para la incorporación de imágenes locales.

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

Antes de empezar, asegúrate de contar con el entorno base:

| Herramienta                                                 | Versión recomendada                                                                   |
| ----------------------------------------------------------- | ------------------------------------------------------------------------------------- |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | `>= 3.47.0` (según `pubspec.lock`)                                                    |
| [Dart SDK](https://dart.dev/get-dart)                       | `^3.14.0` (`>=3.14.0 <4.0.0` en `pubspec.yaml`, incluido con Flutter)                 |
| [Android Studio](https://developer.android.com/studio)      | Para compilación y emulación nativa en Android                                        |
| [Visual Studio Code](https://code.visualstudio.com/)        | Editor recomendado (con extensiones de Flutter y Dart)                                |

---

### Pasos

1. **Navega al directorio del proyecto**

```bash
cd Apps_GR1/src/Semana_10/Clase_18/turismo
```

_(o `cd src/Semana_10/Clase_18/turismo` si ya estás dentro del repositorio)_

2. **Instala las dependencias**

```bash
flutter pub get
```

3. **Ejecuta la aplicación en el navegador (Web)**

```bash
flutter run -d chrome
```

4. **Compilación y ejecución nativa en Android**

La carpeta `android/` no se versiona en el repositorio, por lo que debe regenerarse la primera vez:

```bash
flutter create . --platforms=android   # solo la primera vez
flutter run
```

Para generar el APK de release:

```bash
flutter build apk --release
```

El APK compilado está en [`app-release.apk`](./app-release.apk).

---

## Vista General del Proyecto

| Componente / Archivo    | Responsabilidad                                                                                                                                                    |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `lib/main.dart`         | Punto de entrada (`main`), aplicación raíz `MyApp` (`MaterialApp` + `Scaffold` + `AppBar` + `Column`) y composición de secciones.                                  |
| `TitleSection`          | Widget personalizado con `Padding`, `Row` y `Expanded(Column)` que muestra el título en negrita (`CANTONES DE LA PROVINCIA DE LOJA`), subtítulo, ícono estrella y autor. |
| `TextSection`           | Widget personalizado con `Padding` y `Text` (`softWrap: true`) que renderiza el listado de 10 cantones de la provincia de Loja.                                    |
| `pubspec.yaml`          | Configuración del paquete `turismo` (`v0.1.0+1`), SDK Dart `^3.14.0`, dependencias (`flutter`, `material_ui`, `flutter_lints`) y declaración de `assets/images/`.   |
| `analysis_options.yaml` | Configuración de reglas de análisis estático con `package:flutter_lints/flutter.yaml` y exclusión de directorios generados y de plataformas.                       |
| `assets/images/`        | Carpeta configurada para recursos gráficos locales del proyecto.                                                                                                   |
| `web/`                  | Archivos base (`index.html`, `manifest.json`, `favicon.png` e íconos) para ejecución en navegador web.                                                             |
| `app-release.apk`       | APK compilado en modo release listo para instalar en Android.                                                                                                      |

---

## Calidad de Código y Linter

El proyecto utiliza `flutter_lints` para la verificación estática del código Dart:

```bash
# Analizar errores, advertencias y reglas de estilo
flutter analyze

# Formatear el código fuente
dart format .
```

---

## Autor

Desarrollado por:

- **Ortiz Josué** · EPN · Periodo 2026B
