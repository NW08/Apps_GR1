# Prueba Práctica - Empresa de Logística || `SEMANA 12 - CLASE 22 (16|12|2026)`

> Una empresa de logística traslada autos nuevos desde el patio de un concesionario hasta el punto de entrega (`-0.2105, -78.4910`). La aplicación conecta al conductor y al supervisor de operaciones para monitorear la posición en mapa, detectar frenazos bruscos en tiempo real, emitir alertas por conducción peligrosa y mantener comunicación directa por chat.

---

## Contexto del Proyecto

Aplicación móvil desarrollada en **Flutter** con **Supabase (PostgreSQL + Realtime)** y **OpenStreetMap** sin autenticación (roles definidos directamente en la app y datos operativos precargados):

- **Roles:** conductor (envío de ubicación, monitoreo de acelerómetro y chat) y supervisor de operaciones (mapa en tiempo real, distancia restante al punto de entrega, alertas y chat).
- **Detección de frenazos:** lectura de aceleración lineal (en reposo sobre una mesa ronda `0 m/s²`); un frenazo aislado se registra y dos frenazos en menos de un minuto generan una alerta de conducción peligrosa al supervisor.
- **Simulador de sensor:** interruptor visible entre sensor real y modo simulado, control deslizante para variar la lectura y botón **Simular frenazo** que dispara el flujo completo; el cambio de fuente se resuelve fuera de la pantalla y siempre se indica en interfaz si la lectura es real o simulada.
- **Mapa y rutas:** visualización en OpenStreetMap y cálculo de distancia restante hacia `-0.2105, -78.4910` mediante API de rutas externa.
- **Persistencia en Supabase:** almacenamiento en base de datos y sincronización en tiempo real de mensajes de chat, posiciones enviadas y eventos detectados.
- **Arquitectura:** MVVM con separación de responsabilidades para que la interfaz no acceda directamente al sensor, a Supabase ni a la API de rutas.

---

## Entregables y Verificación

- **Matriz de verificación:** [`logistica/VERIFICACION.md`](./logistica/VERIFICACION.md)
- **Evidencias (capturas de pantalla):** [`logistica/evidencias/`](./logistica/evidencias/)
- **Documentación completa de la aplicación:** [`logistica/README.md`](./logistica/README.md)
- **APK Release:** [`logistica/app-release.apk`](./logistica/app-release.apk) y [GitHub Releases (`NW08/Prueba_Autos`)](https://github.com/NW08/Prueba_Autos/releases)

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

Antes de empezar, asegúrate de contar con el entorno base:

| Herramienta                                                 | Versión recomendada                                    |
| ----------------------------------------------------------- | ------------------------------------------------------ |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | `>= 3.47.0`                                            |
| [Dart SDK](https://dart.dev/get-dart)                       | `^3.14.0` (incluido con Flutter)                       |
| Proyecto de [Supabase](https://supabase.com/)               | Plan gratuito (PostgreSQL + Realtime habilitado)       |
| [Android Studio](https://developer.android.com/studio)      | Para compilación y ejecución nativa en Android         |
| [Visual Studio Code](https://code.visualstudio.com/)        | Editor recomendado (con extensiones de Flutter y Dart) |

---

### Pasos

1. **Clona el repositorio y navega al directorio de la clase**

```bash
git clone https://github.com/NW08/Apps_GR1.git
cd Apps_GR1/src/Semana_12/Clase_22
```

_(o `cd src/Semana_12/Clase_22` si ya estás dentro del repositorio)_

> **Nota:** La aplicación `logistica` se mantiene también en el repositorio independiente [`NW08/Prueba_Autos`](https://github.com/NW08/Prueba_Autos) e integrada en este monorepo mediante `git subtree`:
>
> ```bash
> git remote add prueba_autos git@github.com:NW08/Prueba_Autos.git   # solo la primera vez
> git subtree pull --prefix=src/Semana_12/Clase_22/logistica prueba_autos main --squash
> git subtree push --prefix=src/Semana_12/Clase_22/logistica prueba_autos main
> ```

2. **Configura la base de datos en Supabase**

Ejecuta el script [`logistica/supabase/schema.sql`](./logistica/supabase/schema.sql) en el **SQL Editor** del proyecto de Supabase para crear las tablas (`braking_events`, `vehicle_positions`, `chat_messages`), insertar la posición inicial y habilitar Realtime.

3. **Ingresa a la carpeta `logistica`, instala dependencias y ejecuta la aplicación**

```bash
cd logistica
flutter pub get
flutter run
```

4. **Compila el APK de release**

```bash
flutter build apk --release
```

---

## Vista General del Proyecto

| Componente / Archivo | Responsabilidad                                                                                   |
| -------------------- | ------------------------------------------------------------------------------------------------- |
| `README.md`                | Documentación general de la clase y enlaces a la aplicación y entregables.                          |
| `logistica/VERIFICACION.md` | Registro de verificación por funcionalidad y escenario en modo simulado y real con evidencia.      |
| `logistica/evidencias/`    | Capturas de pantalla que respaldan cada escenario verificado.                                       |
| `logistica/`               | Aplicación Flutter autocontenida (MVVM, OpenStreetMap, Supabase Realtime, simulador y APK release). |

---

## Calidad de Código y Linter

El proyecto usa `flutter_lints` para análisis estático, formateo oficial de Dart y pruebas unitarias:

```bash
# Ejecutar verificación de linter y tipos
flutter analyze

# Formatear el código Dart
dart format .

# Ejecutar pruebas
flutter test
```

---

## Uso de IA y Decisiones Técnicas

Registro resumido de las decisiones técnicas tomadas junto con apoyo de IA durante el diseño y desarrollo del proyecto:

- **Arquitectura (MVVM):** se evaluaron alternativas frente a los requisitos de separación de responsabilidades y se decidió usar MVVM con `provider` y `ChangeNotifier`, manteniendo el cambio entre sensor real y simulador fuera de la interfaz (`SwitchableAccelerometerSource`) para que la pantalla sea independiente de la fuente.
- **API de rutas:** se compararon servicios basados en OpenStreetMap priorizando disponibilidad sin clave API para la defensa; se optó por encadenar tres motores públicos (FOSSGIS OSRM, Project OSRM y FOSSGIS Valhalla en modo OSRM) con manejo explícito de fallo para cumplir el escenario de error de API.
- **Reutilización de base propia:** se decidió aprovechar patrones ya probados en proyectos anteriores del repositorio (`crash_sos` para geolocalización, manejo de errores y estructura de sensores; `novaSync` para publicación Realtime en Supabase), eliminando todo lo ajeno al alcance de la prueba.
- **Base de datos y verificación:** el proyecto de Supabase fue creado y configurado directamente por el autor (incluyendo la ejecución manual de scripts SQL en el SQL Editor) y cada funcionalidad se valida en modo simulado y real en [`VERIFICACION.md`](./VERIFICACION.md).

---

## Autor

Desarrollado por:

- **Ortiz Josué** · EPN · Periodo 2026B
