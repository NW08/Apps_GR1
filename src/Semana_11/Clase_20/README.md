# Proyectos de Flutter (FT_projects) || `SEMANA 11 - CLASE 20 (09|12|2026)`

### Ganchala Eduardo & Ortiz Josué

Se integró esta colección de prácticas y proyectos desarrollados en **Flutter** y **Dart** para la materia de Desarrollo de Aplicaciones Móviles (carpeta `FT_projects`). La colección reúne cinco aplicaciones independientes que cubren fundamentos de interfaz Material y Cupertino, consumo de API REST con MVVM, gestión de estado con `Provider`, diseño adaptativo y un videojuego multi-sensor de física 2D con `sensors_plus` y `CustomPainter`.

La documentación general de la colección está en el [README de `FT_projects`](./FT_projects/README.md).

> **Nota:** El mismo repositorio subtree incluye además la aplicación [`crash_sos`](./FT_projects/crash_sos/README.md), cuya portada y sesión académica corresponden a [`Clase_21`](../Clase_21/README.md).

---

## Proyectos en Esta Clase

| #   | Proyecto                                                               | Carpeta                        | Descripción                                                                                                     |
| --- | ---------------------------------------------------------------------- | ------------------------------ | --------------------------------------------------------------------------------------------------------------- |
| 1   | [**Birdle**](./FT_projects/birdle/README.md)                           | `FT_projects/birdle/`          | Juego tipo Wordle de 5 letras en español con `material_ui`, `AnimatedContainer` y records/switch de Dart 3.     |
| 2   | [**Wikipedia Reader**](./FT_projects/wikipedia_reader/README.md)       | `FT_projects/wikipedia_reader/`| Lector de artículos aleatorios de Wikipedia en español vía API REST (`http`) con patrón MVVM (`ListenableBuilder`). |
| 3   | [**Rolodex**](./FT_projects/rolodex/README.md)                         | `FT_projects/rolodex/`         | Agenda de contactos estilo iOS (`cupertino_ui`) con grupos, índice alfabético A-Z, Slivers y `LayoutBuilder`.   |
| 4   | [**Namer App**](./FT_projects/namer_app/README.md)                     | `FT_projects/namer_app/`       | Generador de combinaciones de palabras en español con favoritos mediante `Provider` y `NavigationRail`.         |
| 5   | [**GraviPulse (Steel Ball Run)**](./FT_projects/gravipulse/README.md)  | `FT_projects/gravipulse/`      | Videojuego multi-sensor de física 2D (`sensors_plus`, `CustomPainter`, `shared_preferences`) con 6 etapas y modo infinito. |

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

1. **Clona el repositorio y navega al directorio de la clase**

```bash
git clone https://github.com/NW08/Apps_GR1.git
cd Apps_GR1/src/Semana_11/Clase_20
```

_(o `cd src/Semana_11/Clase_20` si ya estás dentro del repositorio)_

> **Nota:** La colección `FT_projects` también se mantiene en el repositorio compartido del equipo ([Eduxrd-o/Flutter_proyects](https://github.com/Eduxrd-o/Flutter_proyects)). En el repositorio general se integra mediante `git subtree`, por lo que sus archivos forman parte del repositorio y se sincronizan con:
>
> ```bash
> git remote add ft_projects https://github.com/Eduxrd-o/Flutter_proyects.git   # solo la primera vez
> git subtree pull --prefix=src/Semana_11/Clase_20/FT_projects ft_projects main --squash
> git subtree push --prefix=src/Semana_11/Clase_20/FT_projects ft_projects main
> ```

2. **Ingresa a la carpeta del proyecto deseado e instala las dependencias**

```bash
cd FT_projects/<carpeta_del_proyecto>
flutter pub get
```

3. **Ejecuta la aplicación en el navegador (Web)**

```bash
flutter run -d chrome
```

4. **Compila y ejecuta en Android (Nativo)**

Las carpetas de plataforma (`android/`, y `web/` entre otras) ya vienen versionadas dentro del subtree:

```bash
flutter run
```

Para generar un APK de release:

```bash
flutter build apk --release
```

> **Nota para `gravipulse`:** al utilizar sensores físicos reales (**acelerómetro**, **giroscopio** y **magnetómetro**), se recomienda probarlo en un dispositivo Android físico.

---

## Vista General del Proyecto

| Componente / Archivo               | Responsabilidad                                                                                                                |
| ---------------------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `FT_projects/birdle/`              | Juego Wordle en español (`v0.1.0+1`, `material_ui`, `lib/main.dart`, `lib/game.dart`).                                         |
| `FT_projects/wikipedia_reader/`    | Cliente REST de Wikipedia en español (`v0.1.0+1`, `http`, `material_ui`, `lib/main.dart`, `lib/summary.dart`).                 |
| `FT_projects/rolodex/`             | Agenda Cupertino responsiva (`v0.1.0+1`, `cupertino_ui`, `material_ui`, `lib/data/`, `lib/screens/`).                          |
| `FT_projects/namer_app/`           | Generador de nombres con estado reactivo (`v0.1.0+1`, `provider`, `english_words`, `material_ui`, `lib/main.dart`).            |
| `FT_projects/gravipulse/`          | Videojuego multi-sensor Steel Ball Run (`v1.0.0+1`, `sensors_plus`, `shared_preferences`, motor físico en `lib/engine/` y `test/`). |
| `FT_projects/crash_sos/`           | Aplicativo multi-sensor Crash SOS (`v1.0.0+1`, `sensors_plus`, `geolocator`, `MethodChannel`, APIs OSM, Keystore, 115 pruebas; portada en [`Clase_21`](../Clase_21/README.md)). |
| `FT_projects/capturas/`            | Capturas de pantalla de evidencia de Birdle, Wikipedia Reader, Rolodex y Namer App.                                            |
| `FT_projects/README.md`            | Índice general y guía rápida del repositorio compartido `Flutter_proyects`.                                                    |

---

## Calidad de Código y Pruebas

Cada subproyecto utiliza `flutter_lints` (`^6.0.0`) para análisis estático y el formateador oficial de Dart (y `gravipulse` incluye pruebas de widget en `test/widget_test.dart`):

```bash
# Dentro de FT_projects/<carpeta_del_proyecto>
flutter analyze
dart format .
flutter test
```

---

## Autores

Desarrollado por:

- **Ganchala Eduardo** · Autor de la colección `FT_projects` · EPN · Periodo 2026B
- **Ortiz Josué** · Colaborador en `crash_sos` e integración en monorepo · EPN · Periodo 2026B
