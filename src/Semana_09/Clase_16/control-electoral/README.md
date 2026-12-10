# Control Electoral — Prueba 2 || `SEMANA 09 - CLASE 16 (25|11|2026)`

Aplicación móvil para gestionar, registrar y supervisar el escrutinio electoral de una organización política en **Pichincha / Quito**:
recintos, juntas receptoras del voto (JRV), actas de alcaldía y prefectura con foto y GPS, y un dashboard consolidado.

Desarrollo de Aplicaciones Móviles · ESFOT · EPN · Periodo 2026B · **Equipo 6** (línea base común con Eduardo Ganchala) ·
desarrollo individual de **Josué Ortiz**.

- **APK:** [`app-debug.apk`](app-debug.apk)
- **ADR definitivos:** [`docs/adr/`](docs/adr/) · **Propuestas individuales:** [`docs/adr-propuestas/`](docs/adr-propuestas/)
- **Grupal:** [ADR consolidados](docs/grupal/ADR-CONSOLIDADO.md) · [Acta de consenso](docs/grupal/ACTA-CONSENSO.md) · **Video:** https://youtu.be/Yn3_Y0NRamQ
- **Anexo de uso de IA:** [`docs/uso-ia.md`](docs/uso-ia.md)

---

## Tecnologías ([ADR-001](docs/adr/ADR-001-ionic-angular-standalone.md))

| Elemento | Versión |
|---|---|
| Node.js | v22.x / v26.x o LTS vigente |
| Angular / Angular CLI | 22.3 (TypeScript 6.0) |
| Ionic Angular (standalone) | 9.0 |
| Capacitor | 8.6 · `@capacitor/camera` · `@capacitor/geolocation` |
| Backend | Supabase: PostgreSQL + RLS, Auth, Storage privado, Edge Functions ([ADR-002](docs/adr/ADR-002-supabase-backend.md)) |
| Mapa | Leaflet con teselas de OpenStreetMap ([ADR-009](docs/adr/ADR-009-dashboard-vistas-openstreetmap.md)) |
| Android | Gradle 9.1, AGP 8.13, SDK 36. Terminal: JDK 21. Android Studio: su JBR. |

## Roles y funcionalidades

| Rol | Puede |
|---|---|
| Coordinador provincial (R4) | Listar y crear recintos (sus JRV se generan solas); crear y asignar un coordinador por recinto; ver avance de actas, mapa GPS y dashboard por candidato, por recinto o consolidado, con filtro para excluir actas observadas. |
| Coordinador de recinto (R5) | Ver las mesas de su recinto y su estado; crear veedores; asignar, reasignar o liberar veedores por JRV; corregir datos y fotos de actas. |
| Veedor (R6, R7) | Ver solo sus mesas; registrar y corregir actas de alcaldía y prefectura (5 organizaciones, nulos, blancos, sufragantes) con validación de totales en vivo, foto solo desde la cámara con control de nitidez y GPS como campos del registro. |

Acceso (R2, R3): sin autorregistro; login con la **cédula**; contraseña inicial `Ecuador2026` con **cambio obligatorio**;
recuperación por correo; las cuentas se crean con Edge Functions, sin claves administrativas en la app.

## Instalación y ejecución

Requisitos: Node.js v22.x / v26.x o LTS vigente, Android Studio (SDK 36) y JDK 21. **No se instala nada globalmente**: las CLIs se usan con `npx`.

```bash
cd src/Semana_09/Clase_16/control-electoral   # omite este paso si ya estás dentro de la carpeta
npm install
cp src/environments/environment.example.ts src/environments/environment.ts
cp src/environments/environment.example.ts src/environments/environment.prod.ts   # con production: true
npx ionic serve                     # navegador
```

APK:

```bash
npx ng build && npx cap sync android
cd android && ./gradlew assembleDebug   # o abrir android/ en Android Studio
# resultado: android/app/build/outputs/apk/debug/app-debug.apk
```

## Configuración (sin secretos)

1. Crear un proyecto en Supabase (plan Free). En **Authentication → Sign In / Providers** desactivar el registro público.
2. En el **SQL Editor**, ejecutar en orden `supabase/migrations/20261125000001_esquema_inicial.sql`,
   `supabase/migrations/20261125000002_estado_mesa_guardado.sql` y `supabase/seed.sql` (datos de R1).
3. Crear el coordinador provincial en **Authentication → Users** (contraseña `Ecuador2026`, *Auto Confirm*) y ejecutar el último
   bloque de `seed.sql` con su correo.
4. Desplegar las funciones: `npx supabase login` y
   `npx supabase functions deploy crear-coordinador-recinto crear-veedor --remote=<project-ref> --use-api`.
5. Copiar la URL y la **publishable (anon) key** en `environment.ts` / `environment.prod.ts` (no versionados).

La **service_role key** solo existe como secreto de las Edge Functions; nunca está en la app ni en el repositorio.

## Arquitectura ([ADR-004](docs/adr/ADR-004-arquitectura-capas.md))

```mermaid
flowchart LR
  subgraph Presentación
    F[features/auth · provincial · recinto · veedor · actas]
    S[shared/components · validators]
  end
  subgraph Lógica
    C[core/auth · errors · ui]
    D[domain/models · rules]
    V[device/cámara · GPS · nitidez]
  end
  subgraph Datos
    R[data/repositories · storage · functions]
  end
  F --> C & D & V & R
  R --> SB[(Supabase: RLS · Storage · Edge Functions)]
```

```
src/app/
├── core/       supabase (cliente), auth (servicio con signals y guardas), errors (traducción y handler global), ui (toasts)
├── domain/     models y rules (TypeScript puro: cédula, consistencia del acta)
├── data/       repositories, storage (fotos), functions (Edge Functions)
├── device/     cámara (sin galería), GPS, permisos, nitidez Laplaciana
├── shared/     <app-estado-vista>, formulario de cuentas, validadores
└── features/   auth · provincial · recinto · veedor · actas
supabase/
├── migrations/ esquema, RLS, vistas, índices y estado de mesa
└── functions/  crear-coordinador-recinto · crear-veedor
```

Solo `data/` habla con Supabase. El estado se maneja con **signals** y un tipo `Estado<T>` (cargando, vacío, error con reintento,
éxito) en todas las pantallas ([ADR-005](docs/adr/ADR-005-estado-formularios-navegacion-errores.md)). Las guardas son UX; el
control real lo hace **RLS** en el backend.

## Modelo de datos ([ADR-008](docs/adr/ADR-008-modelo-relacional-rls-storage.md))

```mermaid
erDiagram
  recintos ||--o{ jrv : tiene
  recintos ||--o{ perfiles : "coordinador y veedores"
  perfiles ||--o{ jrv : "veedor asignado"
  jrv ||--o{ actas : "alcalde y prefecto"
  actas ||--o{ acta_votos : votos
  candidaturas ||--o{ acta_votos : recibe
  organizaciones ||--o{ candidaturas : postula
  actas ||--o{ acta_historial : versiones
```

- `actas`: totales, `foto_path` (bucket privado `actas/{recinto}/{jrv}/{dignidad}.jpg`), `lat`, `lng`, `precision_m`,
  `ubicacion_comprobable`, `estado` (VALIDADA, OBSERVADA, CORREGIDA) y `version`.
- `jrv.estado` (PENDIENTE, PARCIAL, COMPLETA, OBSERVADA) se recalcula con un trigger al registrar el acta.
- RPC `guardar_acta`: guarda acta, votos e historial en una transacción y rechaza totales inconsistentes salvo acta observada.
- Vistas con `security_invoker` para el dashboard y el avance.

## Seguridad (R8)

- Un veedor solo lee y escribe las JRV con `veedor_id = auth.uid()`; un coordinador, solo su recinto; el provincial, todo.
- Ninguna política permite operar con la contraseña inicial sin cambiar.
- Demostración: `npm run test:rls` (veedor A no lee, no se asigna ni registra en la mesa del veedor B y no puede crear
  coordinadores).

## Pruebas ([ADR-010](docs/adr/ADR-010-pruebas-errores-monitoreo.md))

| Nivel | Qué | Comando |
|---|---|---|
| 1 | Reglas del dominio (cédula, consistencia del acta, nitidez) | `npm run test:unit` |
| 2 | RLS de Supabase con las cuentas de demostración | `npm run test:rls` (requiere `.env.test`, no versionado) |
| 3 | Lista manual sobre el APK | [`docs/pruebas-manuales.md`](docs/pruebas-manuales.md) |

## Evidencias

| # | Caso | Dónde capturar | Archivo | Captura |
|---|---|---|---|---|
| 1 | Login con cédula (R3) | Pantalla de inicio con la cédula escrita, o el error con credenciales incorrectas | `docs/evidencias/01-login.jpg` | ![Login con cédula (R3)](docs/evidencias/01-login.jpg) |
| 2 | Cambio obligatorio de contraseña (R3) | Pantalla «Nueva contraseña» con los requisitos marcados | `docs/evidencias/02-cambio-clave.jpg` | ![Cambio obligatorio de contraseña (R3)](docs/evidencias/02-cambio-clave.jpg) |
| 3 | Recuperación por correo (R3) | No pasó: no aparece el mensaje de confirmación (pendiente de corrección) | — | — |
| 4 | Creación de cuentas (R2) | Recinto > Veedores con el veedor recién creado (o Provincial > Recintos con el coordinador) | `docs/evidencias/04-cuentas.jpg` | ![Creación de cuentas (R2)](docs/evidencias/04-cuentas.jpg) |
| 5 | Asignación de veedores (R5) | Recinto > Mesas con veedores asignados | `docs/evidencias/05-asignacion.jpg` | ![Asignación de veedores (R5)](docs/evidencias/05-asignacion.jpg) |
| 6 | Acta con consistencia (R6) | Formulario del acta con «Faltan/Sobran N votos» o «El acta cuadra» | `docs/evidencias/06-acta.jpg` | ![Acta con consistencia (R6)](docs/evidencias/06-acta.jpg) |
| 7 | Foto borrosa rechazada (R7) | Aviso de nitidez tras una foto movida | `docs/evidencias/07-nitidez.jpg` | ![Foto borrosa rechazada (R7)](docs/evidencias/07-nitidez.jpg) |
| 8 | Ubicación no comprobable (R7) | Acta guardada sin GPS o permiso denegado | `docs/evidencias/08-permisos.jpg` | ![Ubicación no comprobable (R7)](docs/evidencias/08-permisos.jpg) |
| 9 | Aislamiento del veedor (R8) | Salida de `npm run test:rls` con [OK], o «No tiene acceso a esta mesa» | `docs/evidencias/09-rls.jpg` | ![Aislamiento del veedor (R8)](docs/evidencias/09-rls.jpg) |
| 10 | Dashboard y mapa GPS (R4) | Provincial > Dashboard con barras, y Avance > Mapa GPS | `docs/evidencias/10-dashboard.jpg` | ![Dashboard y mapa GPS (R4)](docs/evidencias/10-dashboard.jpg) |

## Credenciales de demostración

| Rol | Cédula | Contraseña | Recinto |
|---|---|---|---|
| Coordinador provincial | Se entrega a los docentes por el canal privado | secreta | Todos |
| Coordinador de recinto | 1710034065 | Ecuador20261 | Colegio Nacional 24 de Mayo |
| Veedor | 1712345675 | Ecuador20262 | Colegio Nacional 24 de Mayo |

Las cuentas de recinto y veedor son ficticias, creadas solo para la demostración; sus cédulas son sintéticas y válidas por módulo 10.
La cuenta provincial es personal y no se publica.

## Uso de IA

Ver [`docs/uso-ia.md`](docs/uso-ia.md): herramientas, consultas, qué se aceptó o descartó y cómo se validó.

---

## Autor

- **Ortiz Josué** · EPN · Periodo 2026B
