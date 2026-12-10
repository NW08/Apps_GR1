# Control Electoral - Prueba 2 || `SEMANA 09 - CLASE 16 (25|11|2026)`

> Construir una aplicación Ionic para gestionar, registrar y supervisar el escrutinio electoral de una organización política en Pichincha / Quito, con roles, actas con foto y GPS, y un dashboard consolidado, documentando las decisiones de arquitectura mediante ADR.

---

## Contexto del Taller

La **Prueba 2** se resolvió en el **Equipo 6** (línea base común con Eduardo Ganchala) y con desarrollo individual. La aplicación **control-electoral** se construyó con **Ionic**, **Angular (Standalone Components)**, **Capacitor** y **Supabase**:

- **Roles:** coordinador provincial, coordinador de recinto y veedor, con login por cédula, cambio obligatorio de contraseña y cuentas creadas con Edge Functions.
- **Actas:** registro y corrección de actas de alcaldía y prefectura con validación de totales, foto desde la cámara con control de nitidez y GPS.
- **Supervisión:** avance por recinto, mapa con OpenStreetMap y dashboard consolidado con filtro de actas observadas.
- **Seguridad:** PostgreSQL con políticas RLS, Storage privado y credenciales fuera del repositorio.
- **Decisiones:** 10 ADR definitivos, propuestas individuales, documento consolidado y acta de consenso del equipo.

La documentación completa (roles, arquitectura, modelo de datos, seguridad, pruebas, evidencias y anexo de IA) está en el [README de la aplicación](./control-electoral/README.md).

---

## Cómo Instalar y Ejecutar

### Prerrequisitos

Antes de empezar, asegúrate de contar con el entorno base:

| Herramienta                                            | Versión recomendada                                       |
| ------------------------------------------------------ | --------------------------------------------------------- |
| [Node.js](https://nodejs.org/)                         | v22.x / v26.x o LTS vigente                               |
| [npm](https://www.npmjs.com/)                          | v10.x o superior                                          |
| [Ionic CLI](https://ionicframework.com/docs/intro/cli) | Incluido en dependencias o global (`npm i -g @ionic/cli`) |
| Proyecto de [Supabase](https://supabase.com/)          | Plan gratuito                                             |
| [Android Studio](https://developer.android.com/studio) | SDK 36 y JDK 21 para compilación nativa en Android        |
| [Visual Studio Code](https://code.visualstudio.com/)   | Editor de código recomendado                              |

---

### Pasos

1. **Clona el repositorio y navega al directorio de la clase**

```bash
git clone https://github.com/NW08/Apps_GR1.git
cd Apps_GR1/src/Semana_09/Clase_16
```

_(o `cd src/Semana_09/Clase_16` si ya estás dentro del repositorio)_

2. **Instala las dependencias raíz de la clase**

```bash
npm install
```

3. **Ingresa a la carpeta `control-electoral` e instala las dependencias de la aplicación**

```bash
cd control-electoral
npm install
```

4. **Configura Supabase y las credenciales**

Sigue la sección **Configuración (sin secretos)** del [README de la aplicación](./control-electoral/README.md) (migraciones, `seed.sql`, Edge Functions) y crea los archivos de entorno, que no se versionan:

```bash
cp src/environments/environment.example.ts src/environments/environment.ts
cp src/environments/environment.example.ts src/environments/environment.prod.ts   # con production: true
```

5. **Ejecuta el servidor de desarrollo local en el navegador**

```bash
npx ionic serve
```

6. **Compila y sincroniza con Android Studio (Nativo)**

```bash
npx ng build
npx cap sync android   # android/ sí se versiona (permisos y wrapper Gradle 9.1)
cd android && ./gradlew assembleDebug   # o abrir android/ en Android Studio
```

El APK entregado está en [`control-electoral/app-debug.apk`](./control-electoral/app-debug.apk).

---

## Calidad de Código y Linter

El proyecto incluye scripts configurados para análisis estático, formateo y pruebas:

```bash
# Ejecutar verificación de linter, tipos y estilos Prettier
npm run lint

# Aplicar correcciones automáticas de eslint y formateo Prettier
npm run lint:fix

# Pruebas unitarias y prueba de políticas RLS
npm run test:unit
npm run test:rls
```

---

## Autor

Desarrollado por:

- **Ortiz Josué** · EPN · Periodo 2026B
