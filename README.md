# KanBea (antes FlowDesk)

Aplicación web interna para un equipo de dos personas (lead + desarrollador). Reemplaza el tablero Kanban físico y añade revisiones por par, documentación, métricas de flujo, acuerdos y feedback privado con estructura SBI.

**Costo objetivo:** $0/mes usando capas gratuitas (Supabase Free, Render Free, Cloudflare Pages Free).

**Estado actual:** FASES 0–5 implementadas más los módulos de gobernanza del proyecto (requisitos/HU, riesgos/RSK y decisiones/DEC): fundación, Kanban, revisiones, documentación, métricas, acuerdos y feedback SBI. El 14/12/2026 el rol `practicante` se convirtió en `desarrollador` (se conserva el rol para compatibilidad), se retiraron reportes de avance e incidencias y la navegación pasó a una navbar primaria. KanBea usa tarjetas con `pending`, gestión de usuarios y roles de equipo solo para el lead, acuerdos dentro del tablero y una capa visual en tonos claros de azul con botones primarios. `svelte-check`, build de producción y `dotnet build` en 0 errores; las migraciones 0001–0013 se aplicaron a un Supabase real. La auditoría completa de RLS con los roles actuales, Realtime con dos usuarios y el despliegue quedan en el checklist manual.

---

## 1. Stack

| Capa | Tecnología | Versión fijada |
|---|---|---|
| Frontend | SvelteKit + TypeScript + Tailwind CSS | SvelteKit 3.5.2 · Svelte 5.60.2 · TS 6.0.3 · Tailwind 4.3.5 |
| UI | DaisyUI 5 sobre Tailwind 4 (tema `flowdesk`) | `daisyui@5.8.3` |
| Adaptador frontend | `@sveltejs/adapter-cloudflare` | 8.0.4 (modo Pages) |
| Backend | ASP.NET Core Web API (C#) | `net8.0` |
| Base de datos / Auth / Realtime | Supabase (Postgres + GoTrue + Realtime) | Free tier |
| Despliegue frontend | Cloudflare Pages vía GitHub Actions | Free |
| Despliegue backend | Render (Docker) | Free |

> **Nota sobre SvelteKit 3:** ya no existe `svelte.config.js`; la configuración del adaptador y del compilador vive en `frontend/vite.config.ts`. No lo borres ni lo muevas. Los imports internos usan `#lib/*` (no `$lib`), y las variables públicas se declaran en `frontend/src/env.ts` y se leen desde `$app/env/public`.

> **Cloudflare Pages:** el proyecto usa `@sveltejs/adapter-cloudflare@8.0.4` en modo Pages. `frontend/wrangler.toml` declara `pages_build_output_dir = ".svelte-kit/cloudflare"` y el build genera `_worker.js` + `_routes.json` en esa carpeta. El despliegue se automatiza con `.github/workflows/deploy-frontend-pages.yml` usando `wrangler pages deploy`.

> **Nota sobre TypeScript:** se fijó 6.0.3 y no 7.0.2 porque `svelte-check@4.8.0` declara peer `^5 || ^6 || ^7.1`; 7.0.2 no cumple. Cuando salga 7.1 se puede subir.

---

## 2. Arquitectura

```
┌──────────────────────────────┐
│ Navegador                    │
│ SvelteKit (Cloudflare Pages) │
└───────────┬──────────────────┘
            │ supabase-js (CRUD simple, RLS)
            ▼
┌──────────────────────────────┐
│ Supabase                     │
│ Postgres · Auth · Realtime   │
└───────────▲──────────────────┘
            │ conexión Postgres con privilegios (solo backend)
┌───────────┴──────────────────┐
│ ASP.NET Core (Render)        │
│ JWT Supabase · reglas        │
│ de negocio · /health /api/me │
└──────────────────────────────┘
```

- El frontend **lee** directo de Supabase (tablero, perfiles, criterios, documentos, acuerdos) protegido por RLS.
- El frontend **escribe tareas solo por el backend C#** (`/api/tasks`): crear, editar, mover, archivar y validar WIP/transiciones. La migración `0005` revoca `INSERT/UPDATE/DELETE` de `tasks` a `authenticated` para que las reglas no se puedan saltar desde PostgREST.
- El backend C# recibe el **access token de Supabase** en `Authorization: Bearer <token>` y lo valida contra el **JWKS** del proyecto (`/auth/v1/.well-known/jwks.json`, firmas asimétricas ES256/RS256). Para escribir usa la conexión Postgres con privilegios (bypass RLS) **después** de autorizar por rol. El modo `secret`/HS256 queda solo como compatibilidad legacy.
- `task_criteria` sí se escribe directo con RLS: no tiene reglas de flujo.
- Realtime: `tasks` y `reviews` se publican; el tablero se refresca cuando el otro usuario mueve una tarjeta.
- Revisiones, documentación, métricas, acuerdos, feedback y los módulos de proyecto tienen tablas, UI y RLS. Los emails/SLA automáticos siguen pendientes; lo implementado no reemplaza GitHub ni el correo.
- La navegación principal es una **navbar superior** (`Navbar.svelte`): Tablero, Revisiones, Documentación, menú Proyecto (HU/RSK/DEC) y menú Equipo (Métricas, Acuerdos, Feedback y Usuarios para el lead), con menú móvil y acceso a la cuenta.

### API de tareas (FASE 1)

| Método | Ruta | Uso |
|---|---|---|
| `GET` | `/api/tasks?status=` | Lista tareas no archivadas. |
| `GET` | `/api/tasks/{id}` | Detalle de una tarea. |
| `POST` | `/api/tasks` | Crea en `backlog`; el código `FT-/BK-/BUG-/DOC-...` lo asigna Postgres según `kind`. |
| `PUT` | `/api/tasks/{id}` | Edita título, descripción, dueño, tamaño, fecha, PR, evidencia y motivo. |
| `POST` | `/api/tasks/{id}/transition` | Mueve de estado con validación de WIP, dueño, evidencia y bloqueo. |
| `POST` | `/api/tasks/{id}/archive` | Archiva (no borra); deja de aparecer en el tablero. |

Todas exigen `Authorization: Bearer <JWT>` y un perfil `lead`, `desarrollador` o `practicante` (compatibilidad). El patrón no usa esta API.

### API de métricas (FASE 4)

| Método | Ruta | Uso |
|---|---|---|
| `GET` | `/api/metrics` | Agregados de flujo cacheados 5 min; `lead`/`desarrollador`/`practicante` ven el detalle de bloqueos y WIP, el patrón solo los cuatro números y la serie. |
| `GET` | `/api/metrics/export.csv` | CSV de tareas y métricas; solo `lead` (el patrón no descarga datos crudos). |

Ambas exigen JWT; la respuesta del patrón omite `blockedTasks`, `wipByOwner` y el detalle de tareas.

Reglas de flujo:

- **WIP:** 2 tareas `in_progress` para `lead`, 1 para `desarrollador` o `practicante` (máximo 3). El tablero muestra el contador por persona.
- **Dueño:** una tarea no puede entrar en `in_progress` sin `owner_id`; el dueño debe ser lead, desarrollador o practicante.
- **Evidencia:** `done` exige `pr_url` o `evidence`; la columna `tasks.evidence` se añadió en la migración 0004.
- **Bloqueo:** `blocked` exige `blocked_reason`; el trigger calcula `blocked_since` y lo limpia al salir.
- **Transiciones:** `backlog ↔ ready`; `backlog`/`ready` → `in_progress`; `in_progress` → `in_review`/`blocked`/`ready`; `blocked` → `backlog`/`ready`/`in_progress`/`in_review`; `in_review` → `done`/`in_progress`/`blocked`; `done` → `in_progress` (reapertura). No se salta de `backlog` a `done` ni de `ready` a `done`.
- **UI:** drag & drop para ratón; con teclado, abre el detalle y cambia el estado en el formulario. DaisyUI aporta diálogos, campos, badges y avisos accesibles; las animaciones son CSS y respetan `prefers-reduced-motion`.
- **Marca:** tema `flowdesk` en `frontend/src/app.css`: primario `#89023E`, secundario `#18314F`, acento `#FFBE0B`, success `#04A777`; lienzo blanco `#FFFFFF`, superficie `#F7F7F8`, borde `#E5E7EB` y texto `#1F2937`.

Detalle y justificación de cada decisión: [`docs/decisiones-arquitectura.md`](docs/decisiones-arquitectura.md).

---

## 3. Estructura del repositorio

```
KanBea/
├── frontend/                     # SvelteKit 3 + Tailwind 4
│   ├── src/
│   │   ├── routes/
│   │   │   ├── login/            # magic link
│   │   │   ├── auth/callback/    # intercambio de sesión
│   │   │   ├── (app)/board/      # tablero de 7 columnas + DnD
│   │   │   └── (app)/project/    # módulos HU/RSK/DEC/REP/INC
│   │   ├── lib/                  # imports con #lib/*
│   │   │   ├── api/client.ts     # fetch al backend con JWT
│   │   │   ├── supabase/         # cliente navegador
│   │   │   ├── stores/           # sesión/perfil (runes)
│   │   │   ├── project/           # módulos y metadatos de proyecto
│   │   │   └── components/        # Navbar, columna, tarjeta, diálogos, skeletons
│   │   ├── env.ts                # variables públicas validadas
│   │   ├── hooks.server.ts       # cliente Supabase por request
│   │   └── app.css               # Tailwind + tema DaisyUI + animaciones
│   ├── vite.config.ts            # configuración SvelteKit 3
│   └── .env.example
├── backend/FlowDesk.Api/         # ASP.NET Core net8.0
│   ├── Auth/                     # claims del JWT
│   ├── Controllers/              # Health, Me, Tasks
│   ├── Data/                     # Npgsql + Dapper
│   ├── Domain/                   # transiciones de estado
│   ├── Errors/ · Services/ · Validators/
│   ├── Models/ · Contracts/
│   ├── Program.cs
│   ├── Dockerfile
│   └── .env.example
├── supabase/
│   ├── migrations/
│   │   ├── 20261212000100_schema.sql
│   │   ├── 20261212000200_functions.sql
│   │   ├── 20261212000300_rls.sql
│   │   ├── 20261212000400_tasks_evidence.sql
│   │   ├── 20261212000500_tasks_backend_only.sql
│   │   ├── 20261212000600_kinds_reviews_docs.sql
│   │   ├── 20261212000700_agreements_archive.sql
│   │   ├── 20261212000800_feedback_team_only.sql
│   │   ├── 20261214000900_project_modules.sql
│   │   └── 20261214001000_project_module_hardening.sql
│   └── seed.sql
├── docs/
│   ├── decisiones-arquitectura.md
│   ├── rls-policies.md
│   ├── checklist-fase-0.md
│   ├── checklist-fase-1.md
│   ├── checklist-fase-4-5.md
│   └── checklist-proyecto.md
├── .env.example                  # referencia consolidada
└── README.md
```

---

## 4. Requisitos

| Herramienta | Versión mínima | Nota |
|---|---|---|
| Node.js | 20.19+ (recomendado 22 LTS) | En este equipo hay Node 26; funciona. El workflow de Cloudflare Pages construye con Node 22. |
| npm | 10+ | |
| .NET SDK | 8.0 | En este equipo hay SDK 10.0.300; el proyecto apunta a `net8.0` con `RollForward=LatestMajor`. |
| Supabase | Cuenta free | |
| Git | 2.x | |

> Si no tienes runtime .NET 8 instalado, `dotnet run` puede arrancar con el runtime 10 gracias a `RollForward`. Si falla, instala el runtime ASP.NET Core 8 o ejecuta con `DOTNET_ROLL_FORWARD=LatestMajor`.

---

## 5. Puesta en marcha local

### 5.1 Crear el proyecto de Supabase

1. Entra a <https://supabase.com/dashboard> y crea un proyecto.
2. En **Project Settings → API Keys** guarda la **Project URL** y la **publishable key** (`sb_publishable_...`). La publishable key sustituye a la anon key en proyectos nuevos; si tu proyecto aún muestra `anon`, úsala como valor de `PUBLIC_SUPABASE_PUBLISHABLE_KEY`. La **secret key** (`sb_secret_...`) es solo para el backend/scripts; nunca va al navegador.
3. En **Project Settings → JWT Keys**, verifica que haya una **signing key asimétrica** (RS256 por defecto; ES256 también vale) y que `https://<ref>.supabase.co/auth/v1/.well-known/jwks.json` devuelva al menos una clave. Los proyectos creados desde el **1 de mayo de 2025** ya nacen con RSA asimétrico; los anteriores pueden activarlo en el dashboard. Si el proyecto solo tiene JWT secret (HS256), crea/rota a una signing key asimétrica; el backend nuevo valida por JWKS. Si necesitas compatibilidad temporal, usa `Supabase__JwtMode=secret` y el JWT secret (legacy).
4. En **Authentication → URL Configuration**:
   - `Site URL`: `http://localhost:5173`
   - `Redirect URLs`: `http://localhost:5173/auth/callback`
5. En **Authentication → Providers → Email**, deja habilitado Email. El login de la app usa **magic link**; en desarrollo también puedes habilitar el formulario de contraseña (ver 5.3.1).
6. En **Authentication → Settings**, desactiva **Allow new users to sign up** cuando termines las pruebas. Así nadie externo se registra.

**Mapa de credenciales:** no confundas estos valores; salen de sitios distintos.

| Valor | Dónde sale | Nota |
|---|---|---|
| `PUBLIC_SUPABASE_URL` / `Supabase:Url` | **Project Settings → API → Project URL** | `https://<ref>.supabase.co`, sin `/` final |
| `PUBLIC_SUPABASE_PUBLISHABLE_KEY` | **Project Settings → API Keys → Publishable key** | `sb_publishable_...`; es pública. Si el proyecto es legacy, usa la `anon` key |
| `SUPABASE_SECRET_KEY` (solo scripts) | **Project Settings → API Keys → Secret keys** | `sb_secret_...`; no va al navegador ni es la contraseña de la base |
| `ConnectionStrings:Supabase` | Botón **Connect** (arriba a la derecha) → **Session pooler** o **Transaction pooler** | Usuario `postgres.<ref>`, contraseña de la base; puerto `5432` (session) o `6543` (transaction) |
| Contraseña de la base | Se define al crear el proyecto; se resetea en **Project Settings → Database → Reset database password** | No es la `secret key` ni el JWT secret |
| `JwtMode` | No sale de Supabase | Para proyectos nuevos: `jwks`; legacy HS256: `secret` |
| JWKS URL | Se deriva: `https://<ref>.supabase.co/auth/v1/.well-known/jwks.json` | Verifícala en **Project Settings → JWT Keys** |
| `Cors:AllowedOrigins:0` | No sale de Supabase | Local: `http://localhost:5173`; producción: dominio de Cloudflare Pages |
| `PUBLIC_API_URL` | No sale de Supabase | Local: `http://localhost:5080`; producción: URL de Render |
| `Site URL` / `Redirect URLs` | **Authentication → URL Configuration** | Local: `http://localhost:5173` y `/auth/callback` |
| Emails del seed | `supabase/seed.sql` | Para magic link usa el formulario de la app, no **Generate link** (PKCE) |

### 5.2 Aplicar esquema, funciones y RLS

En el **SQL Editor** de Supabase, ejecuta en este orden:

1. `supabase/migrations/20261212000100_schema.sql`
2. `supabase/migrations/20261212000200_functions.sql`
3. `supabase/migrations/20261212000300_rls.sql`
4. `supabase/migrations/20261212000400_tasks_evidence.sql` (columna `evidence`)
5. `supabase/migrations/20261212000500_tasks_backend_only.sql` (tasks: solo lectura para `authenticated`)
6. `supabase/migrations/20261212000600_kinds_reviews_docs.sql` (IDs por tipo, revisiones y documentación)
7. `supabase/migrations/20261212000700_agreements_archive.sql` (archivado de acuerdos)
8. `supabase/migrations/20261212000800_feedback_team_only.sql` (feedback solo equipo interno)
9. `supabase/migrations/20261214000900_project_modules.sql` (HU, RSK, DEC, REP, INC)
10. `supabase/migrations/20261214001000_project_module_hardening.sql` (autor de incidencia no falsificable)
11. `supabase/migrations/20261214001100_developer_role_and_cleanup.sql` (rol `desarrollador`, retira reportes/incidencias y actualiza RLS)
12. `supabase/migrations/20261214001200_task_pending_and_lead_user_creation.sql` (campo `pending` y creación de usuarios por el lead)
13. `supabase/migrations/20261214001300_team_roles.sql` (catálogo de roles de equipo y asignación múltiple)
14. `supabase/seed.sql`

Cada archivo es idempotente en lo posible (`create ... if not exists`, `drop policy if exists`). Si usas la CLI de Supabase:

```bash
supabase link --project-ref TU_REF
supabase db push
```

> El seed inserta usuarios directamente en `auth.users`. Si tu proyecto cambió columnas del esquema `auth`, crea los usuarios desde el dashboard y ajusta solo la parte de `profiles`, tareas y demás datos.

### 5.3 Usuarios de prueba

El seed crea:

| Usuario | Email | Rol | Contraseña de respaldo |
|---|---|---|---|
| Gamaliel | `lead@flowdesk.local` | `lead` | `FlowDesk123!` |
| Desarrollador | `practicante@flowdesk.local` | `desarrollador` (el email conserva el nombre histórico) | `FlowDesk123!` |

**Magic link y correos `.local`:** Supabase rechaza direcciones como `*.local`. Para probar el login:

1. Edita los usuarios del seed para usar correos reales y confirmados.
2. Configura **Resend como SMTP de Supabase Auth**; los pasos exactos están en [`docs/resend-setup.md`](docs/resend-setup.md).
3. Como alternativa sin correo, usa Supabase CLI local con Inbucket (`supabase start`, correo en `http://localhost:54324`).

No uses **Authentication → Users → Generate link** con esta app: el flujo usa PKCE y ese enlace no tiene el verificador del navegador, así que el callback falla con "El enlace no se pudo validar".

El login de la interfaz usa **magic link**. En desarrollo puedes mostrar además un formulario de contraseña; ver 5.3.1.

#### 5.3.1 Login por contraseña (solo desarrollo)

El formulario de contraseña está detrás de un doble candado: la variable `DEV_PASSWORD_LOGIN` y el modo `dev` de SvelteKit. Un build de producción **no** lo muestra aunque la variable llegue a `true`.

1. En `frontend/.env`, pon `DEV_PASSWORD_LOGIN=true` y reinicia Vite.
2. En **Authentication → Users**, crea el usuario con un correo real o selecciona uno existente. Usa **Reset password** / **Update password** para asignarle una contraseña y confirma el correo (`email_confirmed_at`).
3. Abre `/login`; debajo del formulario de correo aparece **Usar contraseña (solo desarrollo)**.
4. Si sale "Correo o contraseña incorrectos", revisa en este orden: el usuario existe, el correo está confirmado y la contraseña es la que acabas de asignar.
5. En producción deja `DEV_PASSWORD_LOGIN=false`. No pongas la secret key de Supabase en el frontend.

El seed incluye `lead@flowdesk.local` y `practicante@flowdesk.local` con `FlowDesk123!`, pero Supabase puede rechazar dominios `.local` en flujos de correo. Para el login por contraseña, lo más seguro es usar correos reales creados desde el dashboard.

### 5.4 Backend

```powershell
cd backend/FlowDesk.Api
Copy-Item .env.example .env   # referencia; .NET no lo carga automáticamente
```

Configura las variables en la sesión (PowerShell):

```powershell
$env:ASPNETCORE_ENVIRONMENT = "Development"
$env:ConnectionStrings__Supabase = "postgresql://postgres.TU_REF:TU_PASSWORD@aws-0-REGION.pooler.supabase.com:5432/postgres"
$env:Supabase__Url = "https://TU_REF.supabase.co"
$env:Supabase__JwtMode = "jwks"
$env:Cors__AllowedOrigins__0 = "http://localhost:5173"
dotnet run
```

Con `jwks` **no** necesitas `Supabase__JwtSecret`: el backend descarga y cachea el JWKS del proyecto (10 min). Si el endpoint no responde o no tiene claves, el arranque no falla, pero la primera petición autenticada devuelve `401` y el log muestra el error del JWKS. Para proyectos legacy con HS256: `Supabase__JwtMode=secret` + `Supabase__JwtSecret`.

O con user-secrets (solo desarrollo). Se guarda fuera del repo, en `%APPDATA%\Microsoft\UserSecrets\<UserSecretsId>\secrets.json`, y `init` añade `<UserSecretsId>` al `.csproj`. Ejecuta desde la raíz del repo:

```powershell
dotnet user-secrets init --project backend/FlowDesk.Api/FlowDesk.Api.csproj

dotnet user-secrets set "Supabase:Url" "https://TU_REF.supabase.co" --project backend/FlowDesk.Api/FlowDesk.Api.csproj
dotnet user-secrets set "Supabase:JwtMode" "jwks" --project backend/FlowDesk.Api/FlowDesk.Api.csproj
dotnet user-secrets set "ConnectionStrings:Supabase" "postgresql://postgres.TU_REF:TU_PASSWORD@aws-0-REGION.pooler.supabase.com:5432/postgres" --project backend/FlowDesk.Api/FlowDesk.Api.csproj
dotnet user-secrets set "Cors:AllowedOrigins:0" "http://localhost:5173" --project backend/FlowDesk.Api/FlowDesk.Api.csproj

# Verifica sin imprimir valores en capturas:
dotnet user-secrets list --project backend/FlowDesk.Api/FlowDesk.Api.csproj

$env:ASPNETCORE_ENVIRONMENT = "Development"
dotnet run --project backend/FlowDesk.Api/FlowDesk.Api.csproj
```

`dotnet run` lee `launchSettings.json` y deja `Development`; los user-secrets **solo** se cargan en Development. Si tu proyecto es legacy HS256, añade aparte:

```powershell
dotnet user-secrets set "Supabase:JwtMode" "secret" --project backend/FlowDesk.Api/FlowDesk.Api.csproj
dotnet user-secrets set "Supabase:JwtSecret" "TU_JWT_SECRET" --project backend/FlowDesk.Api/FlowDesk.Api.csproj
```

Para un proyecto nuevo **no** configures `Supabase:JwtSecret`.

Comprueba:

```bash
curl http://localhost:5080/health
# {"status":"ok","db":"up","utc":"..."}
```

Swagger (solo Development): <http://localhost:5080/swagger>

> `ConnectionStrings__Supabase` usa **Session pooler** (puerto 5432) o la conexión directa. Para el Transaction pooler (6543) revisa la nota de Npgsql en `docs/decisiones-arquitectura.md`.

### 5.5 Frontend

```powershell
cd frontend
Copy-Item .env.example .env
# edita .env con tu URL y publishable key (sb_publishable_...)
npm install --include=dev
npm run dev
```

> Si tu entorno tiene `NODE_ENV=production` o `npm config get omit` devuelve `dev`, npm omite las devDependencies y `svelte-kit` no queda instalado. En ese caso usa `npm install --include=dev`. Fue el caso de este equipo. La UI usa `daisyui@5.8.3`; el tema de marca está en `frontend/src/app.css`.

Abre <http://localhost:5173>, introduce tu email y revisa el buzón. Tras el callback irás a `/board`. El tablero permite arrastrar tarjetas; si usas teclado, abre el detalle con Enter y cambia el estado en el formulario.

---

## 6. Despliegue

### 6.1 Supabase (producción)

1. En **Project Settings → API Keys** confirma que el proyecto tiene **publishable key** (`sb_publishable_...`) y **secret key** (`sb_secret_...`); en **JWT Keys**, una **signing key asimétrica** (RS256/ES256). Copia solo la publishable al frontend.
2. Para un proyecto nuevo, pega el contenido de `supabase/setup.sql` en el **SQL Editor** (consolida las 13 migraciones en orden) y ejecútalo una sola vez. Alternativa: aplica `supabase/migrations/*.sql` en orden o usa `supabase db push`. El seed de usuarios demo es aparte y no debe usarse en producción.
3. En **Authentication → URL Configuration** añade:
- `Site URL`: `https://kanbea.pages.dev` (o tu dominio propio)
- `Redirect URLs`: `https://kanbea.pages.dev/auth/callback`
4. Desactiva el registro público.
5. Verifica que RLS está activo en todas las tablas: `docs/rls-policies.md`.

### 6.2 Backend en Render

1. Crea un **Web Service** conectado al repositorio.
2. Root Directory: `backend/FlowDesk.Api`.
3. Runtime: **Docker** (usa el `Dockerfile` incluido). Alternativa nativa: build `dotnet publish -c Release -o out`, start `dotnet out/FlowDesk.Api.dll`.
4. Plan: Free.
5. Health Check Path: `/health`.
6. Variables de entorno:

| Variable | Valor |
|---|---|
| `ASPNETCORE_ENVIRONMENT` | `Production` |
| `ConnectionStrings__Supabase` | Connection string de Supabase (Session pooler) |
| `Supabase__Url` | `https://TU_REF.supabase.co` |
| `Supabase__JwtMode` | `jwks` |
| `Supabase__JwksUrl` | opcional; por defecto se deriva de `Supabase__Url` |
| `Cors__AllowedOrigins__0` | `https://kanbea.pages.dev` |
| `Cron__Secret` | secreto aleatorio (FASE 2) |
| `Email__ResendApiKey` | vacío por ahora (FASE 2) |

> **Legacy:** solo si el proyecto no tiene signing keys asimétricas, añade `Supabase__JwtMode=secret` y `Supabase__JwtSecret`. Para proyectos nuevos no configures el JWT secret: el backend valida por JWKS.

7. El contenedor escucha en `$PORT` (Render) o en `8080` por defecto. No fijes el puerto a mano.
8. **Cold start:** el plan free duerme tras ~15 min de inactividad. La primera petición puede tardar 30–60 s. El frontend no bloquea la carga del tablero con el backend: `/api/me` se pide después del render y muestra un aviso si la API está despertando.

### 6.3 Frontend en Cloudflare Pages (solo frontend, vía GitHub Actions)

> El frontend usa `@sveltejs/adapter-cloudflare@8.0.4` en modo Pages. `frontend/wrangler.toml` fija `pages_build_output_dir = ".svelte-kit/cloudflare"`. El build genera `_worker.js`, `_routes.json` y los assets en `frontend/.svelte-kit/cloudflare/`. **No** se despliega el backend; Render sigue encargándose de la API.

1. En Cloudflare, crea el proyecto de Pages **una sola vez** (nombre `kanbea`):
   - Opción dashboard: **Workers & Pages → Create → Pages → Direct Upload**, nombre `kanbea`, rama de producción `main`.
   - Opción CLI: `cd frontend; npx wrangler pages project create kanbea --production-branch=main`.
2. En GitHub, configura los secretos del repositorio (**Settings → Secrets and variables → Actions**):

   | Secreto | Valor |
   |---|---|
   | `CLOUDFLARE_API_TOKEN` | Token con permiso *Cloudflare Pages: Edit* |
   | `CLOUDFLARE_ACCOUNT_ID` | ID de la cuenta de Cloudflare |
   | `PUBLIC_SUPABASE_URL` | URL del proyecto Supabase |
   | `PUBLIC_SUPABASE_PUBLISHABLE_KEY` | Publishable key (`sb_publishable_...`) o anon key legacy |
   | `PUBLIC_API_URL` | URL pública del backend en Render, sin `/` final |

   Los tres `PUBLIC_*` se pueden guardar como *Secrets* o como *Variables*; el workflow los lee de *Secrets*.
3. El workflow [deploy-frontend-pages.yml](.github/workflows/deploy-frontend-pages.yml) se ejecuta en cada push a `main` que toque `frontend/**`, y también se puede lanzar a mano con **Run workflow**.
4. Flujo del workflow: `npm ci` en `frontend` → `npm run check` → `npm run build` con las variables públicas → `wrangler pages deploy .svelte-kit/cloudflare --project-name=kanbea --branch=main`.
5. En Supabase (**Authentication → URL Configuration**), añade:
   - `Site URL`: `https://kanbea.pages.dev` (o tu dominio propio)
   - `Redirect URLs`: `https://kanbea.pages.dev/auth/callback`
6. En Render, añade `https://kanbea.pages.dev` a `Cors__AllowedOrigins__0` (usa un índice nuevo si ya hay otro origen) y reinicia el servicio.
7. Deploy local (opcional, requiere `npx wrangler login`): `cd frontend; npm run deploy`. Para publicar un build previo: `npm run deploy:prebuilt`.
8. Dominio propio (opcional): añádelo al proyecto de Pages en Cloudflare y actualiza Supabase, CORS y `PUBLIC_API_URL` si aplica.

> **Nota de build:** el proyecto ya no usa `cf deploy` ni `cloudflare.config.ts`. El adaptador debe ser la rama 8.x (no 10.x) para conservar la salida de Pages; si se actualiza a una versión mayor, revisar primero la compatibilidad con `pages_build_output_dir`.

### 6.4 Verificación post-deploy

- [ ] `/health` responde 200 con `db: up`.
- [ ] `https://<ref>.supabase.co/auth/v1/.well-known/jwks.json` devuelve al menos una clave RS256/ES256.
- [ ] `/api/me` con `Supabase__JwtMode=jwks` responde 200 y no requiere `JwtSecret`.
- [ ] Magic link llega y redirige a `/board`.
- [ ] El tablero muestra las 7 columnas y las tareas del seed.
- [ ] `/api/me` devuelve el rol correcto (visible en la barra lateral).
- [ ] Un usuario `desarrollador` **no** puede leer `feedback` ajeno ni cambiar su rol.
- [ ] El desarrollador puede crear una tarea desde el tablero; el lead la ve sin recargar.
- [ ] Mover a `in_progress` sin dueño devuelve 422 y muestra el aviso.
- [ ] El tercer `in_progress` del lead (WIP 2) devuelve 409.
- [ ] Pasar a `done` sin PR ni evidencia devuelve 422.
- [ ] Bloquear sin motivo no se puede guardar.
- [ ] `authenticated` recibe error al intentar `insert/update/delete` directo en `tasks` (migración 0005).
- [ ] El bundle del frontend no contiene `sb_secret_...`, `SUPABASE_SECRET_KEY`, `service_role` ni `JWT_SECRET`.
- [ ] CORS solo permite el dominio del frontend.

---

## 7. Seguridad

- **Rotación pendiente:** una versión de `.env.example` contenía la `secret key` y la contraseña real de Postgres; ya se reemplazaron por placeholders. Rota ambas credenciales en Supabase y actualiza `ConnectionStrings__Supabase`/`SUPABASE_SECRET_KEY`. La contraseña también apareció en un log de health antes de sanearlo.
- **RLS es la capa de autorización** para las lecturas y para el CRUD directo que queda (criterios, documentos, acuerdos, feedback, revisiones). No la desactives "temporalmente".
- Las **tareas** se escriben solo por el backend C# desde la migración 0005; `authenticated` conserva únicamente `SELECT`.
- La **secret key** (`sb_secret_...`, o `service_role` legacy) vive solo en el backend. Nunca en variables `PUBLIC_*`. La **publishable key** (`sb_publishable_...`) es pública por diseño y va en el navegador; no confiere privilegios por sí sola, RLS sigue mandando.
- En proyectos nuevos el backend **no guarda JWT secret**: valida los access tokens contra el JWKS público. El `JWT secret` (HS256) solo se usa si activas explícitamente `Supabase__JwtMode=secret` como compatibilidad legacy.
- El login es **magic link**. El formulario de contraseña solo existe en desarrollo y requiere `DEV_PASSWORD_LOGIN=true`; el código exige `dev`, así que un build de producción no lo muestra.
- `feedback` es privado entre `from_id` y `to_id`; ni el lead ni el patrón pueden leerlo (política RLS explícita).
- El rol `patron` no tiene acceso directo a `tasks` ni `reviews`; usa funciones `security definer` que devuelven solo columnas seguras (`patron_tasks`, `patron_reviews`).
- Desactiva el registro público en Supabase.
- Si se filtra una signing key, rota las claves en Supabase y espera a que el backend refresque el JWKS (máximo 10 min); para invalidar sesiones, rota también el refresh token. Si se filtra la secret key, rótala de inmediato: equivale a acceso total a la base.
- HTTPS obligatorio en producción (Render y Cloudflare lo dan por defecto).

Las transiciones, el WIP, la evidencia y el motivo de bloqueo se validan en `TaskService`; el frontend no puede saltarlos porque `authenticated` ya no tiene `INSERT/UPDATE/DELETE` sobre `tasks`. Queda una dependencia: el backend usa la cadena de conexión Postgres con privilegios (usuario `postgres`/pooler), así que si esa credencial o la secret key se filtran, la protección desaparece. Se mitiga manteniéndolas solo en Render. Ver `docs/decisiones-arquitectura.md` §5 y §22.

---

## 8. Comandos útiles

```bash
# Frontend
cd frontend
npm run check        # svelte-check + TypeScript
npm run build        # build de producción (adapter-cloudflare)
npm run dev

# Backend
cd backend/FlowDesk.Api
dotnet build
dotnet run
```

---

## 9. Solución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| `401` en `/api/me` | Issuer/audiencia incorrectos, JWKS sin claves o token expirado | Verifica `Supabase__Url` sin barra final, que `Supabase__JwtMode=jwks` y que `https://<ref>.supabase.co/auth/v1/.well-known/jwks.json` devuelva claves ES256/RS256. Si usas `secret`, revisa `Supabase__JwtSecret`. |
| `CORS` bloqueado | Origen no listado | Añade el origen exacto (sin `/` final) a `Cors__AllowedOrigins__N` y reinicia Render. |
| `relation "profiles" does not exist` | Migraciones no aplicadas | Ejecuta `supabase/setup.sql` o las 13 migraciones en orden (0001–0013). |
| `permission denied for table tasks` al mover | Falta la migración 0005 o la conexión usa el rol `anon`/`authenticated` | Aplica 0005 y confirma que `ConnectionStrings__Supabase` usa el usuario `postgres` (pooler) o una credencial con privilegios, no la publishable key. |
| `La tarea necesita dueño para entrar en curso` | El detalle no envió `ownerId` | Asigna dueño en el diálogo antes de guardar el estado `in_progress`. |
| `WIP excedido` | El lead ya tiene 2 tareas en curso | Termina/revisa una antes de abrir otra; el límite está en `TaskService`. |
| El seed falla en `auth.users` | Cambios en el esquema de Auth | Crea los usuarios desde el dashboard y ejecuta solo la parte de datos. |
| Magic link no llega | Email `.local`, SMTP free limitado o dominio sin verificar | Usa un correo real y configura Resend como SMTP ([guía](docs/resend-setup.md)); no uses "Generate link" con PKCE. |
| Build de Cloudflare falla por Node | Node antiguo | El workflow usa Node 22; si usas el panel, fija `NODE_VERSION=22`. |
| `npm install` no instala `svelte-kit` | `NODE_ENV=production` u `omit=dev` | `npm install --include=dev`. |
| El deploy falla buscando `.svelte-kit/cloudflare` | Falta `frontend/wrangler.toml` con `pages_build_output_dir` o se actualizó el adaptador a 10.x | Restaura `wrangler.toml` y mantén `@sveltejs/adapter-cloudflare` en 8.x; ejecuta `npm run build`. |
| GitHub Actions falla con "Falta la variable PUBLIC_..." | Faltan secretos del repositorio | Configura los cinco secretos de la tabla de §6.3 y vuelve a ejecutar el workflow. |
| El deploy de Pages pide proyecto | No existe `kanbea` en Cloudflare | Créalo con `npx wrangler pages project create kanbea --production-branch=main` o desde el dashboard. |
| Primera carga lenta | Render free dormido | Espera el cold start; el aviso de la UI permite reintentar. |

---

## 10. Estado por fases

| Fase | Contenido | Estado |
|---|---|---|
| 0 | Fundación: repo, Supabase, RLS, seed, auth, layout, tablero, README | ✅ local + integración parcial |
| 1 | Kanban: DaisyUI, drag & drop, CRUD, transiciones, WIP, evidencia, Realtime | ✅ local + integración parcial |
| 2 | Revisiones por par: cola, plantillas y detalle | ✅ local; SLA/emails pendientes |
| 3 | Documentación Markdown, búsqueda y códigos DOC | ✅ local |
| 4 | Métricas: throughput, cycle time, bloqueos, SLA y vista del patrón | ✅ local + integración real |
| 5 | Acuerdos archivables y feedback SBI privado | ✅ local + integración real |
| 6 | Opcional: PDF, webhooks GitHub | ⏳ |
| Proyecto | Requisitos (HU), riesgos (RSK), decisiones (DEC), reportes (REP), incidencias (INC) y navbar | ✅ local + integración real |

Checklist verificable de la FASE 0: [`docs/checklist-fase-0.md`](docs/checklist-fase-0.md).
Checklist verificable de la FASE 1: [`docs/checklist-fase-1.md`](docs/checklist-fase-1.md).
Checklist verificable de la FASE 4/5: [`docs/checklist-fase-4-5.md`](docs/checklist-fase-4-5.md).
Checklist verificable de los módulos de proyecto y la navbar: [`docs/checklist-proyecto.md`](docs/checklist-proyecto.md).

---

## 11. Capturas del rediseño

Tema `flowdesk` (DaisyUI 5): lienzo blanco `#FFFFFF`, primario `#89023E`, secundario `#18314F`.

### Login

![Login de FlowDesk](docs/screenshots/login.png)

### Tablero

![Tablero Kanban con DaisyUI](docs/screenshots/board.png)

### Crear tarjeta

![Diálogo para crear una tarjeta](docs/screenshots/crear-tarjeta.png)

### Detalle de tarjeta

![Detalle editable de una tarjeta](docs/screenshots/detalle-tarjeta.png)

---

## 12. Revisiones por par y documentación

Estos módulos adelantan parte de las fases 2 y 3. La migración que los habilita es `supabase/migrations/20261212000600_kinds_reviews_docs.sql`.

### 12.1 Códigos por tipo

Cada tarjeta recibe un código legible según su `kind`; el consecutivo es independiente por tipo. La migración recodifica las tarjetas viejas `T-00N` y el trigger `tasks_set_code` asigna el código en altas nuevas.

| Tipo (`kind`) | Prefijo | Uso |
|---|---|---|
| `frontend` | `FT-` | Interfaz Svelte, estilos, accesibilidad |
| `backend` | `BK-` | API C#, reglas, persistencia |
| `bug` | `BUG-` | Defecto reportado y reproducible |
| `docs` | `DOC-` | ADR, runbook, guía o decisión |
| `ops` | `OPS-` | Despliegue, CI/CD, infraestructura |
| `qa` | `QA-` | Casos, regresión, evidencia de prueba |
| `ux` | `UX-` | Investigación, flujo, prototipo |
| `security` | `SEC-` | RLS, auth, dependencias, datos |
| `data` | `DATA-` | Esquema, migraciones, consultas |

Las revisiones usan `RXP-00N` y los documentos `DOC-00N`. En el tablero, el chip de la tarjeta muestra el icono y el prefijo del tipo.

### 12.2 Revisiones

- Rutas: `/reviews` (cola con pendientes, cambios pedidos y aprobadas) y `/reviews/[id]` (detalle).
- Cada revisión guarda `code` (`RXP-00N`), tarea asociada, tipo (`CRN`, `PLN`, `COD`, `SEC`, `TST`, `RSK`, `DOC`, `DAT`), artefacto, complejidad y resultado (`pending`, `accepted`, `rejected`, `partial`).
- El checklist es un JSON con estado `si`/`no`/`na` y observación por punto. Las plantillas están en `frontend/src/lib/reviews/templates.ts`: 8 tipos de revisión (CRN, HU, ECU, MCU, casos de prueba, prototipo, EIU y checklist técnico) con 66 puntos destilados de las 82 filas del Excel de referencia del equipo.
- `Aceptar` marca `approved`/`accepted`; `Rechazar` marca `changes_requested`/`rejected`. El PR sigue viviendo en GitHub: aquí solo se registra el enlace y el resultado.

### 12.3 Documentación

- Ruta `/docs`: lista, búsqueda por título/cuerpo con `tsvector`, filtros por tipo y estado.
- Tipos: `adr`, `runbook`, `charter`, `decision`, `risk`, `other`. El editor es textarea Markdown con vista previa (no WYSIWYG) y plantillas para ADR, runbook y risk.
- Los documentos tienen `code` (`DOC-00N`) y se leen sin exponer HTML crudo: el preview usa `marked` y se muestra como Markdown estructurado.

### 12.4 Capturas

### Revisiones

![Cola de revisiones por par](docs/screenshots/revisiones.png)

### Detalle de revisión

![Checklist de revisión con SI/NO/NA](docs/screenshots/review-detalle.png)

### Documentación

![Lista de documentos del equipo](docs/screenshots/documentacion.png)

---

## 13. Métricas, acuerdos y feedback (FASE 4/5)

### 13.1 Métricas

- Ruta `/metrics`; los agregados los calcula `GET /api/metrics` en C# (Npgsql + Dapper) con caché de 5 minutos, no el frontend.
- Cuatro números: throughput de 8 semanas, cycle time promedio/mediana, bloqueos abiertos con edad y SLA de revisiones; una gráfica de barras por semana.
- La vista del patrón (`patron`) recibe solo los números y la serie: el backend omite `blockedTasks`, `wipByOwner` y detalles de tareas.
- Export CSV: `/api/metrics/export.csv`, solo `lead`.

### 13.2 Acuerdos

- Ruta `/agreements`: lista de acuerdos vigentes, alta con categoría (`wip`, `dod`, `review_sla`, `publicacion`, `otro`), edición, fijado y archivado.
- `archived_at` conserva el historial; el equipo puede archivar, solo `lead` puede borrar (RLS).

### 13.3 Feedback SBI

- Ruta `/feedback`: formulario situación/conducta/impacto y listas de recibido/enviado.
- La RLS lo hace privado entre `from_id` y `to_id`; el patrón no lo ve. No hay edición de filas ajenas ni borrado desde la UI.

### Capturas

![Métricas de flujo](docs/screenshots/metricas.png)

![Acuerdos del equipo](docs/screenshots/acuerdos.png)

![Feedback SBI privado](docs/screenshots/feedback.png)

---
## 14. Módulos de proyecto, navbar y rediseño

La migración `supabase/migrations/20261214000900_project_modules.sql` añadió la gestión de proyecto inspirada en las plantillas SIDIENE / ISO/IEC 29110. La migración `20261214001100_developer_role_and_cleanup.sql` retira reportes de avance e incidencias, incorpora el rol `desarrollador` y reescribe las políticas RLS que mencionaban `practicante`; los archivos 0009/0010 siguen en el historial y se ejecutan antes de 0011.

### 14.1 Navegación

- `frontend/src/lib/components/Navbar.svelte` sustituye a la antigua sidebar.
- En escritorio: Tablero, Revisiones, Documentación, menú **Proyecto** (Requisitos, Riesgos, Decisiones) y menú **Equipo** (Métricas, Acuerdos, Feedback SBI y, solo para el lead, Usuarios).
- En móvil hay un botón de menú desplegable. La cuenta y el cierre de sesión están en el extremo derecho.
- Rutas: `/project` redirige a `/project/requirements`; cada módulo usa `/project/[module]`.

### 14.2 Módulos

| Módulo | Ruta | Tabla | Código | Campos principales |
|---|---|---|---|---|
| Requisitos / historias | `/project/requirements` | `requirements` | `HU-00N` | título, rol, necesidad, beneficio, criterios, prioridad, tamaño, estado, dueño, tarea relacionada |
| Riesgos | `/project/risks` | `risks` | `RSK-00N` | probabilidad, impacto, magnitud y prioridad calculadas, mitigación, contingencia, estado |
| Decisiones | `/project/decisions` | `decisions` | `DEC-00N` | contexto, alternativas, decisión, justificación, consecuencias, riesgos, contingencia, fecha |
Las tarjetas muestran código, estado, prioridad, dueño y vínculo con la tarea cuando existe. Los tabs de módulo usan enlaces reales (`/project/requirements`, `/project/risks`, `/project/decisions`). La explicación de cada módulo y el significado de las siglas viven en **Información** (`/info`).

### 14.3 Permisos

- `lead`, `desarrollador` y `practicante`: lectura y escritura (crear/editar).
- `patron`: lectura de Requisitos, Riesgos y Decisiones, sin escritura.
- Solo `lead`: eliminación.
- Solo `lead`: crear cuentas del equipo desde `/team/users` mediante la función `create_team_member` (alta en Supabase Auth + perfil). Nadie puede asignarse rol `lead` desde allí.
- Roles de equipo: `/team/users` también permite al lead asignar varios roles de especialidad (`frontend`, `backend`, `fullstack`, `ui_ux`, `qa`, `devops`, `data`, `security`, `mobile`, `product`, `agile`, `tech_writer`, etc.) a cualquier perfil, incluido el suyo, mediante un selector múltiple con buscador y `replace_profile_roles`. Los roles de equipo describen especialidades; los permisos siguen dependiendo de `profiles.role`.
- El cliente escribe directo por PostgREST con RLS; no hay endpoints C# nuevos para estos módulos.

### 14.4 Verificación

- `npm run check`: 0 errores, 17 warnings de estado local en formularios.
- `npm run build`: correcto con adaptador Cloudflare.
- Migraciones 0009, 0010, 0011, 0012 y 0013 aplicadas a Supabase real.
- Altas y bajas PostgREST probadas en las tablas de proyecto (201/204, filas de prueba limpiadas).
- Alta de un requisito desde la UI probada y limpiada; navbar, tabs y modal revisados en 1600 px.
- La barra lateral antigua (`Sidebar.svelte`) ya no se usa; la navegación es `Navbar.svelte`.

### 14.5 Rediseño visual y UX

- Navbar con el color primario (`#89023E`), iconos de Phosphor y menús de Proyecto/Equipo; tooltips reducidos a lo mínimo (el significado de las siglas vive en Información).
- Tema DaisyUI: `primary #89023E`, `secondary #18314F`, `accent #FFBE0B`; `error #89023E`.
- Mascota **Flo** (SVG propio) en login, cabeceras, guía y estados vacíos.
- Componentes `Mascot.svelte`, `Tooltip.svelte`, `FriendlyNotice.svelte`, `ProjectTabs.svelte`, `SkeletonCard.svelte`, `SkeletonBoard.svelte` y `SkeletonList.svelte`.
- Sidebar colapsable reemplazada por navbar; tablero con modo “Todas en fila” (scroll horizontal) y “En bloques” (wrap), 7 columnas en orden (Pendiente + los 6 estados).
- Capturas de verificación locales: `rework-login.png`, `rework-requirements.png`, `rework-board.png`.
- **Atlas modular (2026-12-14):** dirección visual aplicada en todo el flujo. Cabeceras planas con gradiente azul→vino, sin blobs decorativos, métricas integradas en franja, paneles con borde de 1 px, columnas del tablero con borde de 4 px y login de dos caras con la izquierda en `bg-primary`. Se aplicó en login, tablero, revisiones, documentación, proyecto, guía, métricas, acuerdos y feedback; capturas en `.superdesign/tmp/atlas-*.png`.
