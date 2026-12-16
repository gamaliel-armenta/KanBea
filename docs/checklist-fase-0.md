# Checklist de cierre · FASE 0

> Registro histórico. La FASE 1 amplió el tablero a 7 columnas y añadió CRUD; para el estado actual usa `docs/checklist-fase-1.md`.

Leyenda: `[x]` verificado en este equipo; `[ ]` pendiente de ejecutar contra un proyecto Supabase real o un despliegue.

## 1. Repositorio y estructura

- [x] Existe `frontend/` con SvelteKit 3, TypeScript estricto y Tailwind 4.
- [x] Existe `backend/FlowDesk.Api/` con ASP.NET Core `net8.0`.
- [x] Existen `supabase/migrations/` y `supabase/seed.sql`.
- [x] Existen `docs/decisiones-arquitectura.md`, `docs/rls-policies.md` y este checklist.
- [x] `.gitignore` excluye `node_modules/`, `.svelte-kit/`, `.netlify/`, `bin/`, `obj/`, `.env` y `.env.*` (salvo `.env.example`).
- [ ] El repositorio tiene remoto en GitHub y un primer commit (hoy es local, sin commits ni remoto).
- [ ] El `package.json` y `package-lock.json` de la raíz (con `fluent-svelte`) no forman parte de FlowDesk; decidir si se eliminan o se mueven antes del primer commit.

## 2. Supabase: esquema, funciones y RLS

- [ ] Ejecutar en orden `20261212000100_schema.sql`, `20261212000200_functions.sql` y `20261212000300_rls.sql`.
- [ ] Ejecutar `supabase/seed.sql` sin errores.
- [ ] `select count(*) from public.profiles;` devuelve 2.
- [ ] `select count(*) from public.tasks;` devuelve 5.
- [ ] `select code, status, owner_id from public.tasks order by code;` muestra los 5 estados del seed.
- [ ] RLS activo en `profiles`, `tasks`, `task_criteria`, `reviews`, `documents`, `agreements` y `feedback` (`select relname, relrowsecurity from pg_class where relnamespace = 'public'::regnamespace;`).
- [ ] Existen las políticas listadas en `docs/rls-policies.md` (`select policyname, tablename from pg_policies where schemaname = 'public';`).
- [ ] `patron_tasks()` y `patron_reviews()` existen y solo devuelven filas con rol `patron`.
- [ ] El trigger `on_auth_user_created` crea un `profile` al insertar en `auth.users`.
- [ ] `tasks` y `reviews` están en la publicación `supabase_realtime`.
- [ ] El seed no se ejecutó en producción con emails reales.

## 3. Backend .NET

- [x] `dotnet build backend/FlowDesk.Api/FlowDesk.Api.csproj -c Release` compila con 0 errores y 0 warnings.
- [ ] Configurar `ConnectionStrings__Supabase`, `Supabase__Url`, `Supabase__JwtMode=jwks` y `Cors__AllowedOrigins__0` (sin `JwtSecret` en proyectos nuevos).
- [ ] `GET /health` responde `200` con `{"status":"ok","db":"up"}`.
- [ ] `GET /api/me` sin token responde `401`.
- [ ] `GET /api/me` con el JWT del lead devuelve `{ id, displayName: "Gamaliel (lead)", role: "lead" }`.
- [ ] `GET /api/me` con el JWT del desarrollador devuelve `role: "desarrollador"`.
- [ ] Un token expirado o firmado con otra clave (o con HS256 en modo `jwks`) responde `401`.
- [ ] CORS rechaza un origen no listado y acepta `http://localhost:5173`.
- [ ] Los logs de Serilog no imprimen el JWT ni la cadena de conexión.
- [ ] Swagger solo está disponible en `Development`.

## 4. Frontend

- [x] `npm run check` termina con 0 errores y 0 advertencias.
- [x] `npm run build` termina correctamente y genera `frontend/build/` y `frontend/.netlify/v1/` (adapter-netlify 7).
- [ ] `npm run dev` arranca en `http://localhost:5173`.
- [ ] `/` redirige a `/login` sin sesión.
- [ ] El formulario de login envía el magic link y muestra el estado de éxito.
- [ ] El enlace del correo vuelve por `/auth/callback` y deja sesión.
- [ ] `/board` sin sesión redirige a `/login`.
- [ ] `/login` con sesión redirige a `/board`.
- [ ] El tablero muestra las 6 columnas: Bandeja, Listo, En curso, Bloqueado, En revisión, Hecho.
- [ ] El tablero muestra las 5 tareas del seed en sus columnas.
- [ ] La tarjeta muestra código, título, dueño, tamaño, fecha y razón de bloqueo cuando aplica.
- [ ] No hay botones de crear/editar/mover en FASE 0 (solo lectura).
- [ ] El badge de WIP muestra "En curso 1 / 2" con el seed.
- [ ] La vista del rol `patron` no muestra tareas individuales.
- [ ] La barra lateral muestra el perfil y el botón de cerrar sesión funciona.
- [ ] La UI es usable a 1280 px y a 390 px; no hay scroll horizontal de página.
- [ ] Navegación por teclado: foco visible en formulario, enlaces y botones.
- [ ] `prefers-reduced-motion: reduce` desactiva transiciones.
- [ ] El HTML declara `lang="es"` y los textos no tienen mojibake.

## 5. Seguridad y RLS (pruebas manuales)

- [ ] El desarrollador **no** puede leer feedback donde no es `from_id` ni `to_id`.
- [ ] El lead **no** puede leer feedback ajeno (aunque sea lead).
- [ ] El desarrollador **no** puede cambiar su `role` a `lead` con un `update` directo.
- [ ] El desarrollador **no** puede borrar tareas; el lead sí.
- [ ] El patrón **no** puede leer `tasks` ni `reviews` directo por PostgREST.
- [ ] El patrón **no** puede leer `documents` de tipo `adr`, `runbook` u `other`.
- [ ] El patrón **no** ve `reviews.notes` ni `checklist` en `patron_reviews()`.
- [ ] El bundle del frontend no contiene `sb_secret_...`, `SUPABASE_SECRET_KEY`, `JWT_SECRET` ni la cadena de conexión.
- [ ] `PUBLIC_*` solo contiene URL y publishable key (`sb_publishable_...`).
- [ ] El registro público de Supabase está desactivado antes de invitar al compañero.
- [ ] Las políticas RLS están probadas con los dos usuarios del seed y, si existe, con un usuario `patron`.

## 6. Despliegue

- [ ] Backend en Render con Docker, `Root Directory=backend/FlowDesk.Api`, health check `/health`.
- [ ] Variables de Render configuradas; `ASPNETCORE_ENVIRONMENT=Production`.
- [ ] Frontend en Netlify, `Base directory=frontend`, `Build command=npm run build`, `Publish directory=build`, `NODE_VERSION=22`.
- [ ] Variables `PUBLIC_SUPABASE_URL`, `PUBLIC_SUPABASE_PUBLISHABLE_KEY` y `PUBLIC_API_URL` en Netlify.
- [ ] `Site URL` y `Redirect URLs` de Supabase apuntan al dominio real (`/auth/callback`).
- [ ] `Cors__AllowedOrigins__0` apunta al dominio real de Workers.
- [ ] `/health` del backend despierta tras el cold start y responde 200.
- [ ] El magic link de producción llega y redirige correctamente.
- [ ] El tablero de producción muestra el seed o los datos reales.

## 7. Criterios de cierre y deuda conocida

**Se considera FASE 0 cerrada cuando** todos los puntos de las secciones 2–6 están marcados, el build local sigue limpio y el README refleja el dominio real.

**Deuda asumida:**
- El adaptador 10 despliega Workers, no Pages (ver ADR §18).
- El seed inserta en `auth.users`; es frágil ante cambios del esquema interno de Supabase.
- El CRUD directo puede saltarse validaciones de transición; se resuelve en FASE 1.
- El WIP 1+1 está recomendado pero no confirmado por el usuario.
- El JWT se valida con HS256; si el proyecto usa claves asimétricas, hay que migrar a JWKS.
