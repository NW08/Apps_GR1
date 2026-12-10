# UrbanInspect - Gestión de Incidencias (Prueba Corregida) || `SEMANA 05 - CLASE 09 (29|10|2026)`

Aplicación móvil desarrollada con **Ionic**, **Angular (Standalone Components)** y **Capacitor** para el reporte, consulta, geolocalización, inspección climática, visualización en mapa y control del ciclo de vida de incidencias de infraestructura urbana en el Distrito Metropolitano de Quito (DMQ). Esta versión corregida de la Clase 08 completa la vista de **detalle de incidencia** con mapa embebido de **OpenStreetMap**, clima actual en el sitio e integración del **cambio de estado** con confirmación de cierre, además de unificar la tarjeta de incidencias (`incidencia-item`), los colores de estado y el panel de inicio como pantalla principal.

> **APK compilado:** Puedes instalar directamente la versión de prueba disponible en [`./app-debug.apk`](./app-debug.apk).

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

| Herramienta                                            | Versión recomendada                                       |
| ------------------------------------------------------ | --------------------------------------------------------- |
| [Node.js](https://nodejs.org/)                         | v22.x o LTS vigente                                       |
| [npm](https://www.npmjs.com/)                          | v10.x o superior                                          |
| [Ionic CLI](https://ionicframework.com/docs/intro/cli) | Incluido en dependencias o global (`npm i -g @ionic/cli`) |
| [Android Studio](https://developer.android.com/studio) | Para compilación y emulación nativa en Android            |
| [Visual Studio Code](https://code.visualstudio.com/)   | Editor de código recomendado                              |

---

### Pasos

1. **Navega al directorio del proyecto**

```bash
cd src/Semana_05/Clase_09/municipio   # en la rama prueba_uno_mejorada: cd municipio
```

2. **Instala las dependencias**

```bash
npm install
```

3. **Inicia el servidor de desarrollo local**

```bash
ionic serve
```

> **Nota:** Si no tienes Ionic instalado de forma global, puedes ejecutar `npx ionic serve`.

4. **Compilación y despliegue nativo en Android**

Para probar la captura de fotos mediante la cámara real del teléfono y el sensor GPS:

```bash
ionic build
npx cap add android   # solo la primera vez (la carpeta android/ no se versiona)
npx cap sync android
npx cap open android
```

5. **Visualiza la aplicación**

- En navegador: `http://localhost:8100/` activando el modo responsive móvil (`F12`).
- En dispositivo físico: Mediante Android Studio seleccionando el dispositivo con depuración USB activada, o instalando directamente [`./app-debug.apk`](./app-debug.apk).

> **Datos de prueba (opcional):** Para poblar MockAPI con 28 incidencias de ejemplo, ejecuta `node scripts/seed.mjs` desde esta carpeta.

---

## Mejoras Incorporadas en Clase 09

- **Vista de detalle completa (`incidencias/:id`):** Muestra fotografía (o ícono del tipo), estado, prioridad, descripción, dirección, sector, fecha de registro, mapa embebido de **OpenStreetMap** con acceso a "Cómo llegar", clima actual en sitio con **Open-Meteo** y control de **cambio de estado** con confirmación antes de cerrar una incidencia como `resuelta`.
- **Tarjeta compartida (`incidencia-item`):** Unifica la presentación en el listado y en seguimiento, con navegación al detalle y conmutador de estrella independiente.
- **Colores y flujo unificados:** La app arranca en el panel de inicio (`inicio.page.*`) con barra de avance y métricas; los colores de estado son consistentes en todas las vistas, el listado evita duplicados/respuestas mezcladas y conserva el scroll al regresar del detalle.

---

## Vista General del Proyecto

| Componente / Archivo           | Responsabilidad                                                                                                                                                                                   |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `inicio.page.*`                | Panel de control inicial (pantalla por defecto) con métricas en tiempo real, barra de avance de resueltas, alerta de prioridad alta y accesos rápidos.                                            |
| `incidencias.page.*`           | Catálogo paginado de incidencias (MockAPI) con infinite scroll, pull-to-refresh, reintento por página sin perder la lista y botón flotante de registro.                                           |
| `detalle.page.*`               | Detalle completo de la incidencia (`incidencias/:id`): foto/ícono, metadatos, mapa embebido de OpenStreetMap, clima actual en el sitio y componente de cambio de estado.                          |
| `registro.page.*`              | Formulario de alta organizado por secciones con validaciones reactivas (Signals), recuperación de borradores, cámara, geolocalización y consulta previa de clima.                                 |
| `seguimiento.page.*`           | Bandeja de incidencias marcadas con estrella, persistidas en `@capacitor/preferences`, con actualización inmediata al desmarcar y pull-to-refresh.                                                |
| `incidencia-item.component.ts` | Tarjeta reutilizable de incidencia compartida entre listado y seguimiento, con navegación al detalle y alternador de seguimiento sin abrir el detalle.                                            |
| `cambio-estado.component.ts`   | Control de transiciones de estado (`pendiente` &rarr; `en_proceso` &rarr; `resuelta`), observación de cierre obligatoria (mín. 5 caracteres) y diálogo de confirmación para cierre definitivo.    |
| `clima.component.ts`           | Componente de verificación meteorológica con Open-Meteo; advierte condiciones de riesgo ante precipitaciones iguales o superiores a 5 mm.                                                         |
| `foto.component.ts`            | Módulo de toma de fotografía con `@capacitor/camera` y vista previa; la imagen se sube a Cloudinary al guardar mediante `imagen.service.ts` (upload preset unsigned).                             |
| `ubicacion.component.ts`       | Obtención de coordenadas mediante sensor GPS (`@capacitor/geolocation`) o digitación manual con validación de rangos de latitud y longitud.                                                       |
| `borrador.service.ts`          | Servicio de respaldo automático en segundo plano (`Preferences`) para recuperar o descartar borradores inconclusos al reabrir el formulario.                                                      |
| `incidencias.service.ts`       | Cliente HTTP CRUD sobre `/incidencias` en MockAPI; expone una versión reactiva para refrescar vistas solo cuando hubo altas o cambios de estado.                                                  |
| `seguimiento.service.ts`       | Almacenamiento local mediante señales y `@capacitor/preferences` para persistir la lista de incidencias en seguimiento.                                                                           |
| `estados.ts`                   | Fuente única de verdad para transiciones permitidas, etiquetas, colores e íconos de estado, tipo y prioridad.                                                                                     |
| `scripts/seed.mjs`             | Script auxiliar en Node.js para poblar el endpoint de MockAPI con 28 incidencias de prueba.                                                                                                       |

---

## Reglas y Validaciones Implementadas

- **Validación de Formulario (Registro):**
  - **Tipo de Incidencia:** Selección obligatoria (luminaria, bache, señalización, alcantarilla, parque).
  - **Descripción:** Texto explicativo obligatorio con longitud mínima de 10 caracteres.
  - **Dirección y Sector:** Campos de texto requeridos para la ubicación referencial.
  - **Prioridad:** Selección requerida (baja, media, alta).
  - **Fotografía obligatoria por prioridad:** Si la prioridad es **Alta**, el registro exige obligatoriamente adjuntar una fotografía.
  - **Geolocalización obligatoria por tipo:** Si el tipo es **Bache**, la ubicación geográfica (latitud y longitud válidas) es mandatoria.
  - **Revisión del clima:** Si se especifican coordenadas geográficas, el operario debe obligatoriamente presionar "Consultar clima" antes de poder guardar el formulario. Si las coordenadas cambian, la validación se reinicia.

- **Flujo de Ciclo de Vida y Transiciones de Estado:**
  - `pendiente` &rarr; puede cambiar a `en_proceso` o `resuelta`.
  - `en_proceso` &rarr; únicamente puede cambiar a `resuelta`.
  - `resuelta` &rarr; **estado final y cerrado** (no se permite revertir a estados anteriores y solicita confirmación antes de aplicarse).
  - **Observación de cierre:** Al marcar una incidencia como `resuelta`, es obligatorio ingresar una observación técnica explicativa de al menos 5 caracteres.

- **Autoguardado y Recuperación de Borrador:**
  - Cada modificación en el formulario se persiste automáticamente en `Preferences`.
  - Al abrir la página de registro o iniciar la app, si existe un borrador previo, se presenta un diálogo para **Continuar** la edición o **Descartar** el borrador definitivamente.
  - Al registrar exitosamente la incidencia, el borrador se purga automáticamente.

---

## Servicios Externos Integrados

| Servicio          | Uso                                   | Justificación Técnica                                                                                                      |
| ----------------- | ------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| **MockAPI**       | Backend de oficina (`/incidencias`)   | API REST simulada con soporte de paginación (`page`, `limit`), ordenamiento y operaciones CRUD.                            |
| **Open-Meteo**    | Inspección climática en sitio         | API meteorológica abierta, sin necesidad de credenciales ni API keys, provee precipitación actual y código WMO.            |
| **Cloudinary**    | Almacenamiento de fotografías         | Carga segura mediante preset unsigned en la nube, optimización de imágenes y generación de URLs públicas permanentes.      |
| **OpenStreetMap** | Mapa embebido de ubicación en detalle | Visualización interactiva embebida de las coordenadas de cada incidencia en la vista de detalle (el acceso externo "Cómo llegar" abre la ubicación en Google Maps). |

---

## Autor

Desarrollado por:

- **Ortiz Josué** · EPN · Periodo 2026B
