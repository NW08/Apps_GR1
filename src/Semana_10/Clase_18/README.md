# Turismo - Primer Proyecto Flutter || `SEMANA 10 - CLASE 18 (02|12|2026)`

Se realizó esta práctica introductoria en la materia de Desarrollo de Aplicaciones Móviles para comenzar el desarrollo multiplataforma con **Flutter** y **Dart**. La aplicación **turismo** construye una interfaz base mediante el paquete `material_ui` (`MaterialApp`, `Scaffold`, `AppBar` y `Column`) estructurada en widgets personalizados (`TitleSection` y `TextSection`) que presentan el encabezado del proyecto y el listado de cantones de la provincia de Loja, dejando configurada la carpeta `assets/images/` en `pubspec.yaml` para incorporar imágenes locales.

La documentación específica de la aplicación está en el [README de `turismo`](./turismo/README.md).

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

Antes de empezar, asegúrate de contar con el entorno base:

| Herramienta                                                 | Versión recomendada                                                                   |
| ----------------------------------------------------------- | ------------------------------------------------------------------------------------- |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | `>= 3.47.0` (según `pubspec.lock`)                                                    |
| [Dart SDK](https://dart.dev/get-dart)                       | `^3.14.0` (`>=3.14.0 <4.0.0` en `pubspec.yaml`, incluido con Flutter)                 |
| [Android Studio](https://developer.android.com/studio)      | Para compilación y ejecución nativa en Android                                        |
| [Visual Studio Code](https://code.visualstudio.com/)        | Editor recomendado (con extensiones de Flutter y Dart)                                |

---

### Pasos

1. **Clona el repositorio y navega al directorio de la clase**

```bash
git clone https://github.com/NW08/Apps_GR1.git
cd Apps_GR1/src/Semana_10/Clase_18
```

_(o `cd src/Semana_10/Clase_18` si ya estás dentro del repositorio)_

2. **Ingresa a la carpeta `turismo` e instala las dependencias**

```bash
cd turismo
flutter pub get
```

3. **Ejecuta la aplicación en el navegador (Web)**

```bash
flutter run -d chrome
```

4. **Compila y ejecuta en Android (Nativo)**

```bash
flutter create . --platforms=android   # solo la primera vez (la carpeta android/ no se versiona)
flutter run
```

Para generar el APK de release:

```bash
flutter build apk --release
```

El APK compilado está en [`turismo/app-release.apk`](./turismo/app-release.apk).

---

## Vista General del Proyecto

| Componente / Archivo            | Responsabilidad                                                                                                                               |
| ------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| `turismo/lib/main.dart`         | Punto de entrada (`main`), widget raíz `MyApp` y widgets personalizados `TitleSection` (título, subtítulo, estrella y autor) y `TextSection`. |
| `turismo/pubspec.yaml`          | Metadatos de la app, SDK Dart `^3.14.0`, dependencias (`flutter`, `material_ui`, `flutter_lints`) y registro de recursos `assets/images/`.    |
| `turismo/analysis_options.yaml` | Reglas de análisis estático basadas en `flutter_lints` y exclusión de directorios generados y de plataformas.                                 |
| `turismo/assets/images/`        | Directorio reservado para imágenes locales del proyecto (declarado en `pubspec.yaml`).                                                        |
| `turismo/web/`                  | Plantilla web (`index.html`, `manifest.json`, íconos) para ejecución directa en navegador.                                                    |
| `turismo/app-release.apk`       | APK compilado en modo release listo para instalar en Android.                                                                                 |
| `turismo/README.md`             | Guía y estructura específica de la aplicación Flutter `turismo`.                                                                              |

---

## Calidad de Código y Linter

El proyecto usa `flutter_lints` para análisis estático y el formateador oficial de Dart:

```bash
# Ejecutar verificación de linter y tipos
flutter analyze

# Formatear el código Dart
dart format .
```

---

## Autor

Desarrollado por:

- **Ortiz Josué** · EPN · Periodo 2026B
