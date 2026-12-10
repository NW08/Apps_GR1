# UrbanInspect - Gestión de Incidencias (Firebase Hosting y APK) || `SEMANA 06 - CLASE 11 (05|11|2026)`

Aplicación móvil y web desarrollada con **Ionic**, **Angular (Standalone Components)**, **Capacitor** y **Firebase Hosting** para el reporte, registro, consulta detallada, geolocalización en mapa, inspección climática y control del ciclo de vida de incidencias de infraestructura urbana en el Distrito Metropolitano de Quito (DMQ). Implementa validación reactiva de formularios con **Angular Signals**, captura de fotografías con subida a **Cloudinary**, geolocalización por hardware o entrada manual con visualización en **OpenStreetMap**, consulta meteorológica en vivo con **Open-Meteo**, autoguardado de borradores, seguimiento local con `@capacitor/preferences`, despliegue web en **Firebase Hosting** y compilación de **APK** nativo para Android.

| Entregable          | Enlace                                                                     |
| ------------------- | -------------------------------------------------------------------------- |
| **Hosting URL**     | <https://app-quito-prueba.web.app>                                         |
| **Project Console** | <https://console.firebase.google.com/project/app-quito-prueba/overview>    |
| **APK**             | [Descargar `app-debug.apk`](./app-debug.apk)                               |

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

| Herramienta                                            | Versión recomendada                                        |
| ------------------------------------------------------ | ---------------------------------------------------------- |
| [Node.js](https://nodejs.org/)                         | v22.x o LTS vigente                                        |
| [npm](https://www.npmjs.com/)                          | v10.x o superior                                           |
| [Ionic CLI](https://ionicframework.com/docs/intro/cli) | Incluido en dependencias o global (`npm i -g @ionic/cli`)  |
| [Firebase CLI](https://firebase.google.com/docs/cli)   | Incluido en dependencias del proyecto (`firebase-tools`)   |
| [Android Studio](https://developer.android.com/studio) | Para compilación y ejecución nativa en Android             |
| [Visual Studio Code](https://code.visualstudio.com/)   | Editor de código recomendado                               |

---

### Pasos

1. **Clona el repositorio y navega al directorio de la aplicación**

```bash
git clone https://github.com/NW08/Apps_GR1.git
cd Apps_GR1/src/Semana_06/Clase_11/municipio
```

_(o `cd src/Semana_06/Clase_11/municipio` si ya estás dentro del repositorio)_

2. **Instala las dependencias**

```bash
npm install
```

3. **Inicia el servidor de desarrollo local**

```bash
npx ionic serve
```

> **Nota:** Se utiliza `npx` para ejecutar Ionic CLI directamente desde las dependencias o la instalación global sin requerir configuración adicional.

4. **Compila para producción y despliega en Firebase Hosting**

```bash
npx ionic build
npx firebase login
npx firebase deploy --only hosting
```

- [`firebase.json`](./firebase.json) publica el directorio `www` (salida de `ng build` configurada en [`angular.json`](./angular.json)) con regla de reescritura hacia `/index.html` para soporte SPA.
- [`.firebaserc`](./.firebaserc) vincula el proyecto local con `app-quito-prueba`.

> **Importante:** Si se vuelve a ejecutar `npx firebase init hosting`, responde **No** a _"File www/index.html already exists. Overwrite?"_ para evitar sobrescribir la aplicación compilada.

5. **Compilación y despliegue nativo en Android (APK)**

Para probar la captura de fotos con cámara física, el sensor GPS y generar el APK:

```bash
npx ionic build
npx cap add android   # solo la primera vez (la carpeta android/ no se versiona)
npx cap sync android
npx cap open android
```

6. **Visualiza la aplicación**

- **En producción (Firebase Hosting):** <https://app-quito-prueba.web.app>
- **En navegador local:** `http://localhost:8100/` activando el modo responsive móvil (`F12`).
- **En dispositivo Android:** mediante Android Studio con depuración USB activada, o instalando directamente [`app-debug.apk`](./app-debug.apk).

---

## Vista General del Proyecto

| Componente / Archivo                          | Responsabilidad                                                                                                                                                                     |
| --------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `src/app/pages/inicio/inicio.page.*`          | Panel de control inicial con métricas en tiempo real (Total, Pendientes, En proceso, Resueltas, Alta abiertas), barra de avance, pull-to-refresh y accesos rápidos.                 |
| `src/app/pages/incidencias/incidencias.page.*`| Catálogo paginado de incidencias (MockAPI) con infinite scroll incremental, pull-to-refresh, reintento por página y navegación hacia el detalle.                                    |
| `src/app/pages/detalle/detalle.page.*`        | Vista completa de cada incidencia (`/incidencias/:id`): fotografía, estado, prioridad, mapa embebido de **OpenStreetMap** con enlace "Cómo llegar", clima en sitio y cambio de estado. |
| `src/app/pages/registro/registro.page.*`      | Formulario de alta con validaciones reactivas basadas en Angular Signals, recuperación de borradores, captura de foto, geolocalización y consulta previa de clima.                  |
| `src/app/pages/seguimiento/seguimiento.page.*`| Bandeja de incidencias marcadas con estrella para monitoreo local, persistidas con `@capacitor/preferences` y con pull-to-refresh.                                                  |
| `src/app/core/incidencia-item/`               | Tarjeta reutilizable de incidencia con miniatura, etiquetas legibles, navegación al detalle y conmutador de seguimiento.                                                            |
| `src/app/core/estado/cambio-estado.component.ts` | Control interactivo de transiciones de estado (`pendiente` &rarr; `en_proceso` &rarr; `resuelta`), confirmación de estado final y observación de cierre obligatoria.             |
| `src/app/core/clima/clima.component.ts`       | Componente de verificación meteorológica con **Open-Meteo**; advierte precipitaciones intensas (&ge; 5 mm).                                                                         |
| `src/app/core/foto/foto.component.ts`         | Captura de fotografía con `@capacitor/camera`, vista previa y subida a **Cloudinary** mediante upload preset unsigned.                                                              |
| `src/app/core/ubicacion/ubicacion.component.ts` | Obtención de coordenadas mediante sensor GPS (`@capacitor/geolocation`) o digitación manual con validación de rangos.                                                             |
| `src/app/core/services/incidencias.service.ts`| Cliente HTTP para operaciones CRUD sobre `/incidencias` en MockAPI y control de recarga reactiva entre vistas.                                                                      |
| `src/app/core/services/borrador.service.ts`   | Autoguardado y recuperación de borradores del formulario en `@capacitor/preferences`.                                                                                               |
| `src/app/core/services/seguimiento.service.ts`| Persistencia local de incidencias marcadas en seguimiento mediante Signals y `@capacitor/preferences`.                                                                              |
| `src/app/core/utils/estados.ts`               | Fuente única de verdad para transiciones permitidas, colores, etiquetas e íconos de estado, tipo y prioridad.                                                                       |
| [`firebase.json`](./firebase.json)            | Configuración de **Firebase Hosting** apuntando a `www/` con reescritura SPA hacia `/index.html`.                                                                                   |
| [`.firebaserc`](./.firebaserc)                | Identificador del proyecto activo en Firebase (`app-quito-prueba`).                                                                                                                 |
| [`capacitor.config.ts`](./capacitor.config.ts)| Configuración de Capacitor (`io.ionic.starter`) y directorio web `www`.                                                                                                             |
| [`app-debug.apk`](./app-debug.apk)            | APK de depuración compilado desde Android Studio.                                                                                                                                   |

---

## Reglas y Validaciones Implementadas

- **Validación de Formulario (Registro):**
  - **Tipo de Incidencia:** selección obligatoria (luminaria, bache, señalización, alcantarilla, parque).
  - **Descripción:** texto explicativo obligatorio con longitud mínima de 10 caracteres.
  - **Dirección y Sector:** campos de texto requeridos para la ubicación referencial.
  - **Prioridad:** selección requerida (baja, media, alta).
  - **Fotografía obligatoria por prioridad:** si la prioridad es **Alta**, es obligatorio adjuntar una fotografía.
  - **Geolocalización obligatoria por tipo:** si el tipo es **Bache**, las coordenadas geográficas (latitud y longitud válidas) son obligatorias.
  - **Revisión del clima:** si se ingresan coordenadas geográficas, se debe consultar el clima antes de guardar; si las coordenadas cambian, la validación se reinicia.

- **Flujo de Ciclo de Vida y Transiciones de Estado:**
  - `pendiente` &rarr; puede cambiar a `en_proceso` o `resuelta`.
  - `en_proceso` &rarr; únicamente puede cambiar a `resuelta`.
  - `resuelta` &rarr; **estado final y cerrado** (requiere confirmación y una observación técnica de al menos 5 caracteres).

- **Autoguardado y Recuperación de Borrador:**
  - Cada modificación del formulario se persiste en `@capacitor/preferences`.
  - Al volver a abrir la pantalla de registro con un borrador pendiente, se ofrece **Continuar** o **Descartar**; al guardar con éxito, el borrador se elimina automáticamente.

---

## Servicios Externos Integrados

| Servicio             | Uso                                 | Justificación Técnica                                                                                              |
| -------------------- | ----------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| **MockAPI**          | Backend REST (`/incidencias`)       | API REST simulada con soporte de paginación (`page`, `limit`), ordenamiento y operaciones CRUD.                    |
| **Cloudinary**       | Almacenamiento de fotografías       | Carga mediante preset unsigned en la nube, optimización de imágenes y generación de URLs públicas permanentes.     |
| **Open-Meteo**       | Inspección climática en sitio       | API meteorológica abierta sin API key que provee precipitación actual y código WMO por coordenadas.                |
| **OpenStreetMap**    | Visualización de mapa en detalle    | Mapa embebido (`export/embed.html`) con marcador en las coordenadas de la incidencia (el acceso externo "Cómo llegar" abre la ubicación en Google Maps). |
| **Firebase Hosting** | Despliegue web en producción        | Alojamiento HTTPS rápido para el build `www/` con soporte SPA configurado en `firebase.json` y `.firebaserc`.      |

---

## Calidad de Código y Linter

El proyecto incluye scripts configurados para análisis estático y formateo de código:

```bash
# Ejecutar verificación de linter, tipos y estilos Prettier
npm run lint

# Aplicar correcciones automáticas de eslint y formateo Prettier
npm run lint:fix
```

---

## Autor

Desarrollado por:

- **Ortiz Josué** · EPN · Periodo 2026B
