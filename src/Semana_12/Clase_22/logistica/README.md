# Logística — Traslado de Vehículos

Aplicación móvil en **Flutter** con arquitectura **MVVM**, **Supabase (PostgreSQL + Realtime)** y **OpenStreetMap** para monitorear el traslado de autos nuevos desde el patio del concesionario hasta el punto de entrega (`-0.2105, -78.4910`).

> Repositorio de respaldo en el monorepo de la materia: [Clase 22 (`NW08/Apps_GR1`)](https://github.com/NW08/Apps_GR1/blob/main/src/Semana_12/Clase_22/README.md).

---

## Alcance Funcional

Sin autenticación (roles definidos en la app y datos operativos precargados para el traslado `traslado-001`):

- **Selección de Rol:** ingreso como **Conductor** o **Supervisor** y salida mediante botón **Salir** deteniendo el envío periódico de posiciones.
- **Detección de Frenazos:** lectura en vivo de aceleración lineal (`userAccelerometerEventStream`, reposo sobre mesa ≈ `0 m/s²`), registro con posición GPS de frenazos aislados sin avisar al supervisor, alerta automática de **conducción brusca** y mensaje del sistema en el chat cuando ocurren 2 frenazos en menos de 1 minuto, y exclusión de aviso cuando los frenazos ocurren con más de 1 minuto de separación.
- **Simulador de Sensor:** interruptor visible (`Modo simulado`), control deslizante (`0–20 m/s²`) y botón **Simular frenazo** que ejecuta el flujo completo de detección; el cambio de fuente se resuelve fuera de la pantalla (`SwitchableAccelerometerSource`) y siempre se indica `Fuente: Real` o `Fuente: Simulado`.
- **Posición en el Mapa:** envío automático de ubicación GPS cada 15 segundos mientras el permiso está concedido, manejo sin cierre cuando el permiso es negado y visualización en tiempo real en OpenStreetMap con marcador móvil del vehículo y marcador fijo del punto de entrega (`-0.2105, -78.4910`).
- **Tiempo Estimado de Llegada:** cálculo de distancia y duración por carretera hacia el punto de entrega mediante cadena de respaldo de APIs OSM sin API key (FOSSGIS OSRM, Project OSRM y FOSSGIS Valhalla en modo OSRM), actualización manual con **Actualizar** y estado de error controlado (`No se pudo calcular el tiempo de llegada` con botón **Reintentar**).
- **Chat en Tiempo Real:** comunicación bidireccional sin recargar entre conductor y supervisor mediante Supabase Realtime, historial ordenado cronológicamente y diferenciación visual de mensajes del **Sistema**.

---

## Arquitectura (MVVM)

La aplicación separa estrictamente la interfaz de usuario de los sensores, la geolocalización, Supabase y la API de rutas:

```text
lib/
├── main.dart                     # Inicialización de Supabase e inyección de dependencias (MultiProvider)
├── core/                         # Constantes operativas y tema Material 3
├── models/                       # Modelos inmutables (roles, lecturas, posiciones, eventos, rutas, chat)
├── domain/                       # Lógica pura en Dart (BrakingDetector)
├── data/
│   ├── sensors/                  # AccelerometerSource, Real, Simulated y SwitchableAccelerometerSource
│   ├── services/                 # Geolocator, Supabase Realtime y OsmRoutingApiService
│   └── repositories/             # BrakingRepository, PositionRepository, RouteRepository, ChatRepository
├── viewmodels/                   # RoleViewModel, DriverViewModel, SensorControlViewModel, SupervisorViewModel, ChatViewModel
└── ui/
    ├── screens/                  # RoleSelectionScreen, DriverScreen, SupervisorScreen, ChatScreen
    └── widgets/                  # SensorSimulatorPanel, DeliveryMapWidget
```

Ningún archivo bajo `lib/ui/` ni `lib/viewmodels/` importa `sensors_plus`, `geolocator`, `supabase_flutter` ni `http`.

---

## Entregables y Verificación

- **Matriz de verificación (simulado y real):** [`VERIFICACION.md`](./VERIFICACION.md)
- **Capturas de evidencia:** [`evidencias/`](./evidencias/)
- **Esquema SQL de Supabase:** [`supabase/schema.sql`](./supabase/schema.sql)
- **APK Release:** [`app-release.apk`](./app-release.apk) (también publicado en [GitHub Releases](https://github.com/NW08/Prueba_Autos/releases))

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

| Herramienta | Versión recomendada |
| --- | --- |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | `>= 3.47.0` (probado en `3.50.3`) |
| [Dart SDK](https://dart.dev/get-dart) | `^3.14.0` (incluido con Flutter) |
| Proyecto de [Supabase](https://supabase.com/) | Plan gratuito con PostgreSQL y Realtime |
| [Android Studio](https://developer.android.com/studio) | Compilación y ejecución nativa en Android (`minSdk 23`) |

### Pasos

1. **Clona el repositorio**

```bash
git clone https://github.com/NW08/Prueba_Autos.git
cd Prueba_Autos
```

2. **Configura la base de datos en Supabase**

Ejecuta [`supabase/schema.sql`](./supabase/schema.sql) en el **SQL Editor** del proyecto de Supabase para crear las tablas (`braking_events`, `vehicle_positions`, `chat_messages`), insertar la posición semilla de `traslado-001` y habilitar la publicación `supabase_realtime`.

3. **Instala dependencias y ejecuta**

```bash
flutter pub get
flutter run
```

4. **Compila el APK de release**

```bash
flutter build apk --release
```

---

## Calidad de Código y Pruebas

```bash
flutter analyze
dart format .
flutter test
```

---

## Uso de IA y Decisiones Técnicas

Resumen del trabajo conjunto y decisiones tomadas durante el desarrollo:

- **Arquitectura MVVM y aislamiento del simulador:** se decidió usar MVVM con `provider` y `ChangeNotifier` (consistente con proyectos previos del autor) y resolver el cambio entre sensor real y simulado fuera de la pantalla mediante `SwitchableAccelerometerSource`, asegurando que `DriverScreen` y `DriverViewModel` no dependan del origen de las lecturas.
- **API de rutas sin vencimiento de claves:** para garantizar disponibilidad durante la defensa sin depender de cuotas de prueba ni claves API, se optó por encadenar tres servicios públicos basados en OpenStreetMap (FOSSGIS OSRM, Project OSRM y FOSSGIS Valhalla en modo OSRM) con timeout de 5 segundos y manejo explícito de fallo sin respaldo silencioso para cumplir el escenario de error de API.
- **Reutilización de base propia:** se aprovecharon patrones ya validados en proyectos propios previos (`crash_sos` para geolocalización, permisos Android y configuración `kotlin.incremental=false` en Windows; `novaSync` para suscripciones y publicación Realtime en Supabase), eliminando todo lo ajeno al alcance.
- **Gestión de Supabase y validación física:** el autor creó y administró directamente el proyecto de Supabase, ejecutó manualmente los scripts SQL en el SQL Editor, definió la división incremental por funcionalidades y escenarios, y ejecutó las pruebas en dispositivo físico Android y emulador documentadas en [`VERIFICACION.md`](./VERIFICACION.md).

---

## Autor

Desarrollado por:

- **Ortiz Josué** · EPN · Periodo 2026B
