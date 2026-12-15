# Rutas

Enrutamiento por archivos de SvelteKit 3. El grupo `(app)` no aparece en la URL; sus layouts exigen sesión. No hay router de configuración.

| URL | Página | +page.server.ts |
|---|---|---|
| `/agreements` | `src/routes/(app)/agreements/+page.svelte` | sí |
| `/board` | `src/routes/(app)/board/+page.svelte` | sí |
| `/docs` | `src/routes/(app)/docs/+page.svelte` | sí |
| `/docs/[id]` | `src/routes/(app)/docs/[id]/+page.svelte` | sí |
| `/docs/new` | `src/routes/(app)/docs/new/+page.svelte` | sí |
| `/feedback` | `src/routes/(app)/feedback/+page.svelte` | sí |
| `/metrics` | `src/routes/(app)/metrics/+page.svelte` | no |
| `/project/[module]` | `src/routes/(app)/project/[module]/+page.svelte` | sí |
| `/project/guide` | `src/routes/(app)/project/guide/+page.svelte` | no |
| `/reviews` | `src/routes/(app)/reviews/+page.svelte` | sí |
| `/reviews/[id]` | `src/routes/(app)/reviews/[id]/+page.svelte` | sí |
| `/reviews/new` | `src/routes/(app)/reviews/new/+page.svelte` | sí |
| `/` | `src/routes/+page.svelte` | sí |
| `/login` | `src/routes/login/+page.svelte` | sí |

## Resumen por página

- **`/login`**: acceso con magic link o contraseña (modo desarrollo), diseño de dos paneles y mascota.
- **`/board`**: tablero Kanban de 6 columnas (Bandeja, Listo, En curso, Bloqueado, En revisión, Hecho), drag & drop, filtros, WIP por persona, realtime y diálogos de crear/editar tarea.
- **`/reviews`**: cola de revisiones por par, pestañas y filtros; detalle con checklist tipo `/reviews/[id]` y creación en `/reviews/new`.
- **`/docs`**: biblioteca de documentos Markdown con búsqueda y filtros; `/docs/new` y `/docs/[id]` para editar/leer.
- **`/project/[module]`**: módulo genérico de proyecto (`requirements`, `risks`, `decisions`), con pestañas, búsqueda, modal CRUD y exportación.
- **`/project/guide`**: guía explicativa de los módulos de proyecto.
- **`/metrics`**: 4 métricas de flujo + gráfica de throughput + CSV.
- **`/agreements`**: acuerdos escritos del equipo, fijados y por categoría.
- **`/feedback`**: feedback SBI privado recibido/enviado.
- **`/`**: raíz con carga/redirección a `/board` o `/login`.

## Archivos de rutas

- `src/routes/(app)/+layout.server.ts`
- `src/routes/(app)/+layout.svelte`
- `src/routes/(app)/agreements/+page.server.ts`
- `src/routes/(app)/agreements/+page.svelte`
- `src/routes/(app)/board/+page.server.ts`
- `src/routes/(app)/board/+page.svelte`
- `src/routes/(app)/docs/+page.server.ts`
- `src/routes/(app)/docs/+page.svelte`
- `src/routes/(app)/docs/[id]/+page.server.ts`
- `src/routes/(app)/docs/[id]/+page.svelte`
- `src/routes/(app)/docs/new/+page.server.ts`
- `src/routes/(app)/docs/new/+page.svelte`
- `src/routes/(app)/feedback/+page.server.ts`
- `src/routes/(app)/feedback/+page.svelte`
- `src/routes/(app)/metrics/+page.svelte`
- `src/routes/(app)/project/+page.server.ts`
- `src/routes/(app)/project/[module]/+page.server.ts`
- `src/routes/(app)/project/[module]/+page.svelte`
- `src/routes/(app)/project/guide/+page.svelte`
- `src/routes/(app)/reviews/+page.server.ts`
- `src/routes/(app)/reviews/+page.svelte`
- `src/routes/(app)/reviews/[id]/+page.server.ts`
- `src/routes/(app)/reviews/[id]/+page.svelte`
- `src/routes/(app)/reviews/new/+page.server.ts`
- `src/routes/(app)/reviews/new/+page.svelte`
- `src/routes/+layout.svelte`
- `src/routes/+page.server.ts`
- `src/routes/+page.svelte`
- `src/routes/auth/callback/+server.ts`
- `src/routes/login/+page.server.ts`
- `src/routes/login/+page.svelte`
