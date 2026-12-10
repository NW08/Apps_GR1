# PokéAPI Flutter - Infinite Scroll || `SEMANA 10 - CLASE 19 (03|12|2026)`

### Ganchala Eduardo & Ortiz Josué

Se realizó esta práctica en la materia de Desarrollo de Aplicaciones Móviles con **Flutter** y **Dart** (carpeta `poke_fl`, paquete `pokemonapi`), tomando como base el repositorio de referencia [jzaldumbide/pokemonapi_flutter](https://github.com/jzaldumbide/pokemonapi_flutter). La aplicación consume la API REST pública de **PokéAPI** mediante `http` y construye la interfaz con `material_ui`, integrando `infinite_scroll_pagination` v5 (`PagingController`, `PagingListener`, `PagedListView` y `RefreshIndicator`) para cargar Pokémon en páginas de 20 elementos, resolver sus sprites y detalles en paralelo mediante `Future.wait`, y ofrecer estados de error y reintento tanto en la primera carga como en páginas adicionales.

La documentación específica de la aplicación está en el [README de `poke_fl`](./poke_fl/README.md).

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

Antes de empezar, asegúrate de contar con el entorno base:

| Herramienta                                                 | Versión recomendada                                                                             |
| ----------------------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | `>= 3.47.0` (según `pubspec.lock`)                                                              |
| [Dart SDK](https://dart.dev/get-dart)                       | `^3.5.4` en `pubspec.yaml` (`>=3.13.0 <4.0.0` resuelto en `pubspec.lock`, incluido con Flutter) |
| [Android Studio](https://developer.android.com/studio)      | Para compilación y ejecución nativa en Android                                                  |
| [Visual Studio Code](https://code.visualstudio.com/)        | Editor recomendado (con extensiones de Flutter y Dart)                                          |

---

### Pasos

1. **Clona el repositorio y navega al directorio de la clase**

```bash
git clone https://github.com/NW08/Apps_GR1.git
cd Apps_GR1/src/Semana_10/Clase_19
```

_(o `cd src/Semana_10/Clase_19` si ya estás dentro del repositorio)_

2. **Ingresa a la carpeta `poke_fl` e instala las dependencias**

```bash
cd poke_fl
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

El APK compilado está en [`poke_fl/app-release.apk`](./poke_fl/app-release.apk).

> **Nota para release en Android:** asegúrate de incluir `<uses-permission android:name="android.permission.INTERNET" />` en `android/app/src/main/AndroidManifest.xml` antes de compilar el APK de release para permitir las peticiones HTTP a PokéAPI.

---

## Vista General del Proyecto

| Componente / Archivo            | Responsabilidad                                                                                                                                                                            |
| ------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `poke_fl/lib/main.dart`         | Punto de entrada (`main`), `PokemonApp`, modelo `PokemonItem` y `PokemonList` con `PagingController`, `PagingListener`, `PagedListView`, `RefreshIndicator`, `http` y `Future.wait`.       |
| `poke_fl/pubspec.yaml`          | Metadatos del paquete `pokemonapi` (`v1.1.0+2`), SDK Dart `^3.5.4` y dependencias (`flutter`, `material_ui`, `http`, `infinite_scroll_pagination`, `cupertino_icons`, `flutter_test`, `flutter_lints`). |
| `poke_fl/analysis_options.yaml` | Reglas de análisis estático basadas en `flutter_lints` y exclusión de directorios generados y de plataformas.                                                                              |
| `poke_fl/test/widget_test.dart` | Prueba de widget que verifica el renderizado inicial del título `Lista de Pokémon` y el botón de actualización (`Icons.refresh`).                                                          |
| `poke_fl/web/`                  | Plantilla web (`index.html`, `manifest.json`, íconos) para ejecución directa en navegador.                                                                                                             |
| `poke_fl/app-release.apk`       | APK compilado en modo release listo para instalar en Android.                                                                                                                                          |
| `poke_fl/README.md`             | Guía y estructura específica de la aplicación Flutter `poke_fl`.                                                                                                                                       |

---

## Calidad de Código y Pruebas

El proyecto usa `flutter_lints` para análisis estático, el formateador oficial de Dart y pruebas de widgets con `flutter_test`:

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
