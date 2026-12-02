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

| Herramienta                                            | Versión recomendada                                       |
| ------------------------------------------------------ | --------------------------------------------------------- |
| [Node.js](https://nodejs.org/)                         | v22.x o LTS vigente actual                                |
| [npm](https://www.npmjs.com/)                          | v10.x o superior                                          |
| [Ionic CLI](https://ionicframework.com/docs/intro/cli) | Incluido en dependencias o global (`npm i -g @ionic/cli`) |
| [Android Studio](https://developer.android.com/studio) | Para compilación y ejecución nativa en Android            |
| [Visual Studio Code](https://code.visualstudio.com/)   | Editor de código recomendado                              |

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
> git remote add smart git@github.com:Eduxrd-o/smartCampus.git   # solo la primera vez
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

4. **Ejecuta el servidor de desarrollo local en el navegador**

```bash
npx ionic serve
```

> **Nota:** Se usa `npx` para ejecutar Ionic CLI directamente desde las dependencias del proyecto.

5. **Compila y sincroniza con Android Studio (Nativo)**

```bash
npx ionic build
npx cap add android   # solo la primera vez (la carpeta android/ no se versiona)
npx cap sync android
npx cap open android
```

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

## Autores

Desarrollado por:

- **Ganchala Eduardo** · EPN · Periodo 2026B
- **Ortiz Josué** · EPN · Periodo 2026B
