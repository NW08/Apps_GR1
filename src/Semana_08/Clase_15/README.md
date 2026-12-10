# Repaso Final - Primer Bimestre || `SEMANA 08 - CLASE 15 (19|11|2026)`

### Ganchala Eduardo & Ortiz Josué

> Repasar lo visto en el primer bimestre (Ionic standalone, navegación por pestañas, servicios, Firebase, sensores y almacenamiento local) partiendo de un proyecto base común.

---

## Contexto del Taller

Para el repaso final se construyó **smartCampus** (carpeta `smart`), una app de campus con **Ionic**, **Angular (Standalone Components)** y **Capacitor** que reúne los temas del bimestre en cuatro pestañas (`src/app/tabs/tabs.routes.ts`):

- **Inicio:** presentación de la app y acceso a cada módulo.
- **Actividades:** CRUD de actividades académicas (tipo, prioridad y estado) en **Firebase Cloud Firestore**.
- **Usuarios:** consumo de una API REST pública (JSONPlaceholder) con `HttpClient`.
- **Dispositivo:** lecturas del acelerómetro con `@capacitor/motion` y nombre del usuario guardado con `@capacitor/preferences`.

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

Antes de empezar, asegúrate de contar con el entorno base:

| Herramienta                                                  | Versión recomendada                                       |
| ------------------------------------------------------------ | --------------------------------------------------------- |
| [Node.js](https://nodejs.org/)                               | v22.x o LTS vigente actual                                |
| [npm](https://www.npmjs.com/)                                | v10.x o superior                                          |
| [Ionic CLI](https://ionicframework.com/docs/intro/cli)       | Incluido en dependencias o global (`npm i -g @ionic/cli`) |
| Proyecto de [Firebase](https://console.firebase.google.com/) | Con **Cloud Firestore** habilitado                        |
| [Android Studio](https://developer.android.com/studio)       | Para compilación y ejecución nativa en Android            |
| [Visual Studio Code](https://code.visualstudio.com/)         | Editor de código recomendado                              |

---

### Pasos

1. **Clona el repositorio y navega al directorio de la clase**

```bash
git clone https://github.com/NW08/Apps_GR1.git
cd Apps_GR1/src/Semana_08/Clase_15
```

_(o `cd src/Semana_08/Clase_15` si ya estás dentro del repositorio)_

> **Nota:** La aplicación `smart` también se mantiene en el repositorio compartido del equipo ([Eduxrd-o/smartCampus](https://github.com/Eduxrd-o/smartCampus)). En el repositorio general se integra mediante `git subtree`, por lo que sus archivos forman parte del repositorio y se sincronizan con:
>
> ```bash
> git remote add smart https://github.com/Eduxrd-o/smartCampus.git   # solo la primera vez
> git subtree pull --prefix=src/Semana_08/Clase_15/smart smart main --squash
> git subtree push --prefix=src/Semana_08/Clase_15/smart smart main
> ```

2. **Instala las dependencias raíz de la clase**

```bash
npm install
```

3. **Ingresa a la carpeta `smart` e instala las dependencias de la aplicación**

```bash
cd smart
npm install
```

4. **Configura las credenciales de Firebase (obligatorio para Actividades)**

Antes de ejecutar o compilar la aplicación, reemplaza los valores de ejemplo (`TU_API_KEY`, `TU_PROYECTO.firebaseapp.com`, `TU_PROYECTO_ID`, `TU_PROYECTO.firebasestorage.app`, `TU_MESSAGING_SENDER_ID`, `TU_APP_ID`) en [`smart/src/environments/environment.ts`](./smart/src/environments/environment.ts) y [`smart/src/environments/environment.prod.ts`](./smart/src/environments/environment.prod.ts) por las credenciales de tu app web de Firebase (con **Cloud Firestore** habilitado). Sin este paso, la pestaña **Actividades** mostrará un error de configuración al intentar conectarse a Firestore.

5. **Ejecuta el servidor de desarrollo local en el navegador**

```bash
npx ionic serve
```

> **Nota:** Se usa `npx` para ejecutar Ionic CLI directamente desde las dependencias del proyecto.

6. **Compila y sincroniza con Android Studio (Nativo)**

```bash
npx ionic build
npx cap add android   # solo la primera vez (la carpeta android/ no se versiona)
npx cap sync android
npx cap open android
```

---

## Vista General del Proyecto

| Componente / Archivo                                                                     | Responsabilidad                                                                                                    |
| ---------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| [`smart/src/app/app.routes.ts`](./smart/src/app/app.routes.ts)                           | Ruta raíz con carga diferida del módulo de pestañas.                                                               |
| [`smart/src/app/tabs/tabs.routes.ts`](./smart/src/app/tabs/tabs.routes.ts) / `tabs.page.*` | Barra de navegación por pestañas (`inicio`, `actividades`, `usuarios`, `dispositivo`) con `loadComponent`.       |
| `smart/src/app/pages/inicio/inicio.page.*`                                               | Pantalla de bienvenida de **smartCampus** y resumen de los módulos disponibles.                                    |
| `smart/src/app/pages/actividades/actividades.page.*`                                     | Gestión CRUD de actividades académicas (crear, listar, marcar como completada y eliminar) con Cloud Firestore.     |
| `smart/src/app/pages/usuarios/usuarios.page.*`                                           | Listado de usuarios consumido desde la API REST pública de JSONPlaceholder.                                        |
| `smart/src/app/pages/dispositivo/dispositivo.page.*`                                     | Lectura en vivo del acelerómetro (`@capacitor/motion`) y persistencia local del nombre (`@capacitor/preferences`). |
| [`smart/src/app/services/actividades.service.ts`](./smart/src/app/services/actividades.service.ts) | Acceso a la colección `actividades` en Cloud Firestore (`addDoc`, `getDocs`, `updateDoc`, `deleteDoc`).   |
| [`smart/src/app/services/usuarios.service.ts`](./smart/src/app/services/usuarios.service.ts) | Cliente HTTP (`HttpClient`) para consultar `https://jsonplaceholder.typicode.com/users`.                        |
| [`smart/src/app/services/dispositivo.service.ts`](./smart/src/app/services/dispositivo.service.ts) | Gestión de listeners de `@capacitor/motion` y almacenamiento clave-valor con `@capacitor/preferences`.    |
| [`smart/src/app/models/actividad.model.ts`](./smart/src/app/models/actividad.model.ts)   | Tipos (`TipoActividad`, `PrioridadActividad`) e interfaz `Actividad`.                                              |
| [`smart/src/app/models/usuario.model.ts`](./smart/src/app/models/usuario.model.ts)       | Interfaz `Usuario` para los registros de JSONPlaceholder.                                                          |
| [`smart/src/environments/environment.ts`](./smart/src/environments/environment.ts) / [`environment.prod.ts`](./smart/src/environments/environment.prod.ts) | Configuración de `firebaseConfig` (contiene placeholders que deben completarse localmente). |
| [`smart/capacitor.config.ts`](./smart/capacitor.config.ts)                               | Configuración de Capacitor (`smartCampus`, `io.ionic.starter`, directorio web `www`).                              |

---

## Calidad de Código y Linter

Dentro de la carpeta `smart/`, el proyecto incluye scripts configurados para análisis estático, formateo de código y pruebas unitarias:

```bash
# Ejecutar verificación de linter, tipos y estilos Prettier
npm run lint

# Aplicar correcciones automáticas de eslint y formateo Prettier
npm run lint:fix

# Ejecutar pruebas unitarias con Vitest
npm run test:unit
```

> **Nota sobre pruebas E2E:** La carpeta `e2e/` no está incluida en el repositorio porque se encuentra excluida en [`smart/.gitignore`](./smart/.gitignore) (`/e2e`). Si necesitas ejecutar pruebas end-to-end (`npm run test:e2e`), deberás crear los archivos de prueba localmente dentro de `smart/e2e/`.

---

## Autores

Desarrollado por:

- **Ganchala Eduardo** · EPN · Periodo 2026B
- **Ortiz Josué** · EPN · Periodo 2026B
