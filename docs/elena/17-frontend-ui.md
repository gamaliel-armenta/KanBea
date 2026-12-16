---
title: "ELENA · Frontend y estándares de interfaz"
type: other
status: active
---

# Frontend y estándares de interfaz

## Stack y arquitectura

- SvelteKit con Svelte 5 (runas), TypeScript, Tailwind CSS 4 y daisyUI 5; salida estática.
- Separación **modelo · controlador · vista**: el modelo no conoce Svelte ni la red; el controlador resuelve consultas/acciones; la vista sólo pinta y hace `bind:`. Los métodos que se pasan como prop deben ser campos flecha.
- Cliente API central con axios (`api` y `admin`) y encabezados `Authorization` + `X-Sesion-Id`. Las rutas de sesión están en `src/lib/api/sesiones.ts`.
- `auth` y alcance por rol/empresa/unidad resueltos en el controlador y en el API; el frontend no es la única barrera.
- Toda consulta lleva en su `queryKey` la firma del alcance para que un cambio de rol/empresa refresque los datos.

## Pantallas y módulos

- `/` dashboard: estado de flota, "Requiere atención", mapa, resumen del día y lista de unidades.
- `/autobuses` flota y catálogo; `/eventos` tabla de eventos; `/rutas` (renombrado "Rutas y recorridos") rutas, puntos de control, historial y recorridos con reproducción.
- `/viajes` y `/viajes/{id}` módulo de viajes.
- `/metricas` reportes de combustible, voltaje y rendimiento; `/geocercas`; `/usuarios`, `/empresas`, `/dispositivos`; `/notificaciones` (Mis notificaciones); `/configuracion`.
- `/mapas` y `/mapa-prueba` sólo en desarrollo.

## Estándares de UI

- **daisyUI primero**: componentes `btn`, `badge`, `card`, `modal`, `table`, `select`, `filter`, `menu`, `alert`, `skeleton`, `stat` y tema `fuel-light` / `fuel-dark`; colores por token, nunca hex suelto.
- **Modales** con `<dialog>` nativo; el foco se aplica una vez y no se pierde al escribir. Los campos de fecha/hora usan los componentes de DaisyUI; los selects múltiples, un multi-select con buscador.
- **Tablas**: encabezados fijos, paginación (10 filas en escritorio, 5 tarjetas en móvil), selección múltiple opcional, Estados vacíos con `skeleton`, texto de estados accesible y acciones con título.
- **Móvil**: tab bar con acción principal central, bottom sheets, FAB, modales con jerarquía invertida de botones (aplicar antes que cancelar), scroll horizontal de tablas y tarjetas colapsables.
- **Mapas**: satélite con calles (Esri) + OSM; marcador con flecha de rumbo; puntos de alerta con el icono y color de su tipo; el punto de la unidad va por encima de la ruta. En todas las reproducciones la vista satelital con calles es la vista por defecto.
- **Accesibilidad**: la paleta se ajustó a contraste WCAG 2.2 AA (rojo `A4031F`, azul `2A4494`/`4BC0D9`, verde/amarillo ajustados); textos con contraste, iconos no redundantes y estados que no dependen sólo del color.
- **Errores**: toasts globales y páginas de error amigables; no mostrar detalles internos de base de datos al usuario final.
- **Filtros**: barra única consistente, filtros de DaisyUI, etiquetas/chips removibles para filtros activos, "Limpiar filtros" y periodo global con rango de fechas unificado.

## Convenciones y deuda

- Claves de `{#each}` por `id`/`clave` único y no nulo; nunca por `imei` (puede ser nulo y romper la lista).
- No importar `#lib/api/*` directo en una vista; hacerlo en el controlador.
- Formato de números/fechas con los helpers de `src/lib/format.ts`.
- `npm run check` puede dar falsos errores por la configuración de TypeScript; usar `svelte-check` con `tsconfig.sveltecheck.json`.
- El build se publica aparte del ZIP de API. `web.config` conserva el rewrite de `/api` y `assets`; las rutas `/api/admin/*` y `/api/*` pueden apuntar a hosts distintos según el entorno.

## Referencias

- Chats de `elena` (nov–dic 2026), sobre todo la rama `frontend-bff-test`.
- `elena/docs/Arquitectura.md`, `Backend y API.md`, `Base de datos.md`, `Decisiones.md`, `Frontend.md`, `Pendientes.md`.
