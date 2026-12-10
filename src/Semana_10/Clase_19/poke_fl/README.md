# PokéAPI Flutter - Infinite Scroll || `SEMANA 10 - CLASE 19 (03|12|2026)`

### Ganchala Eduardo & Ortiz Josué

Aplicación móvil y web desarrollada con **Flutter**, **Dart** y **`material_ui`** para la materia de Desarrollo de Aplicaciones Móviles. El proyecto (`pokemonapi`, ubicado en la carpeta `poke_fl`) parte del repositorio de referencia de clase [jzaldumbide/pokemonapi_flutter](https://github.com/jzaldumbide/pokemonapi_flutter) e integra desplazamiento infinito paginado mediante `infinite_scroll_pagination` v5 (`PagingController`, `PagingListener` y `PagedListView`), actualización deslizante con `RefreshIndicator`, consumo REST con `http` y carga en paralelo de detalles e imágenes con `Future.wait` (20 Pokémon por página desde PokéAPI).

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

Antes de empezar, asegúrate de contar con el entorno base:

| Herramienta                                                 | Versión recomendada                                                                             |
| ----------------------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | `>= 3.47.0` (según `pubspec.lock`)                                                              |
| [Dart SDK](https://dart.dev/get-dart)                       | `^3.5.4` en `pubspec.yaml` (`>=3.13.0 <4.0.0` resuelto en `pubspec.lock`, incluido con Flutter) |
| [Android Studio](https://developer.android.com/studio)      | Para compilación y emulación nativa en Android                                                  |
| [Visual Studio Code](https://code.visualstudio.com/)        | Editor recomendado (con extensiones de Flutter y Dart)                                          |

---

### Pasos

1. **Navega al directorio del proyecto**

```bash
cd Apps_GR1/src/Semana_10/Clase_19/poke_fl
```

_(o `cd src/Semana_10/Clase_19/poke_fl` si ya estás dentro del repositorio)_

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

> **Nota para release en Android:** asegúrate de incluir `<uses-permission android:name="android.permission.INTERNET" />` en `android/app/src/main/AndroidManifest.xml` antes de compilar el APK de release para permitir las peticiones HTTP a PokéAPI.

---

## Vista General del Proyecto

| Componente / Archivo                | Responsabilidad                                                                                                                                                                                                                                                                                        |
| ----------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `lib/main.dart`                     | Punto de entrada (`main`), aplicación raíz `PokemonApp` (`MaterialApp` con tema Material 3) y composición de la pantalla principal `PokemonList`.                                                                                                                                                      |
| `PokemonItem`                       | Modelo de datos inmutable que almacena `id`, `name` e `imageUrl` (`sprites['front_default']`) de cada Pokémon recuperado desde la API.                                                                                                                                                                 |
| `PokemonList` / `_PokemonListState` | Widget con estado que gestiona la paginación mediante `PagingController<int, PokemonItem>`, consulta lotes de 20 Pokémon en PokéAPI con carga paralela de detalles (`Future.wait`) y renderiza la lista con `RefreshIndicator`, `PagingListener`, `PagedListView` e indicadores de error y reintento.  |
| `pubspec.yaml`                      | Configuración del paquete `pokemonapi` (`v1.1.0+2`), SDK Dart `^3.5.4` y dependencias (`flutter`, `material_ui`, `http`, `infinite_scroll_pagination`, `cupertino_icons`, `flutter_test`, `flutter_lints`).                                                                                            |
| `analysis_options.yaml`             | Configuración de reglas de análisis estático con `package:flutter_lints/flutter.yaml` y exclusión de directorios generados y de plataformas.                                                                                                                                                         |
| `test/widget_test.dart`             | Prueba de widgets que verifica el renderizado de `PokemonApp`, el título `Lista de Pokémon` y el botón de recarga (`Icons.refresh`).                                                                                                                                                                   |
| `web/`                              | Archivos base (`index.html`, `manifest.json`, `favicon.png` e `icons/`) para ejecución en navegador web.                                                                                                                                                                                               |
| `app-release.apk`                   | APK compilado en modo release listo para instalar en Android.                                                                                                                                                                                                                                          |

---

## Calidad de Código y Pruebas

El proyecto utiliza `flutter_lints` para la verificación estática y `flutter_test` para las pruebas de widgets:

```bash
# Analizar errores, advertencias y reglas de estilo
flutter analyze

# Formatear el código fuente
dart format .

# Ejecutar las pruebas automatizadas
flutter test
```

---

## Autores

Desarrollado por:

- **Ganchala Eduardo** · EPN · Periodo 2026B
- **Ortiz Josué** · EPN · Periodo 2026B
