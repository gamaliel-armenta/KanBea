# Decisiones de arquitectura · FlowDesk

Este documento registra las decisiones tomadas para las FASES 0–5, y las que quedan abiertas. La regla es: cada decisión debe poder explicarse en una frase y debe tener una alternativa descartada con su motivo.

## Resumen

| # | Decisión | Alternativa descartada | Motivo corto |
|---|---|---|---|
| 1 | Monorepo `frontend/` + `backend/` | Dos repos separados | Un solo historial, PRs atómicos y despliegues coordinados para 2 personas. |
| 2 | Controllers en C# | Minimal APIs | Módulos explícitos, validación por controlador y testabilidad; el equipo ya usa este estilo. |
| 3 | Npgsql + Dapper | Entity Framework Core | Consultas SQL explícitas y agregadas; menos magia y menos peso. |
| 4 | Access token Supabase validado por JWKS (ES256/RS256) | Cookies propias / Auth0 / HS256 | Proyectos nuevos de Supabase usan claves asimétricas; el backend solo valida, sin guardar secretos. |
| 5 | Lectura directa a Supabase; **escritura de tareas por backend** | CRUD directo de tareas | Las reglas WIP/transición no se pueden saltar desde PostgREST; criteria sigue directo. |
| 6 | RLS + funciones `security definer` para el patrón | RLS plana | RLS no oculta columnas (`notes`, `description`); las funciones devuelven solo lo permitido. |
| 7 | Cron externo (cron-job.org) | Hangfire / Quartz.NET | Render free duerme; un scheduler en proceso no es fiable. |
| 8 | Resend | SendGrid | API más simple y 100 emails/día suficientes. |
| 9 | Magic link | Password + recuperación | Menos superficie de ataque y menos fricción; no hay que almacenar contraseñas. |
| 10 | SvelteKit 3 + Tailwind 4 + TS 6.0.3 + DaisyUI 5 | Bajar a SvelteKit 2 / componentes propios | Kit 3 es el estable; TS 6.0.3 es el máximo compatible; DaisyUI evita reinventar formularios accesibles y permite un tema de marca coherente. |
| 11 | `blocked` como columna en la app | Bandera sobre la tarjeta | El modelo de datos pedido incluye `blocked` como estado; la app lo muestra como columna. |
| 12 | WIP **2 lead + 1 practicante** (literal) | 1+1 (recomendado en el proceso) | Se implementa el pedido literal y se expone en la UI; se puede bajar a 1+1 con una constante. |
| 13 | Drag & drop HTML5 propio + movimiento por diálogo | `svelte-dnd-action` | Control total, sin dependencia extra y con alternativa de teclado en el detalle. |
| 14 | `daisyui` 5.8.3 | `fluentui-svelte` 0.8.3 / `fluent-svelte` 1.6.0 | DaisyUI se integra con Tailwind 4 y permite tema propio; Fluent se retiró tras el rediseño pedido. |

---

## 1. Monorepo

**Decisión:** un repositorio con `frontend/`, `backend/`, `supabase/` y `docs/`.

**Por qué:** el equipo es de dos personas y el contrato de datos (schema + tipos) cambia junto con la UI y la API. Un PR puede tocar migración, endpoint y pantalla sin coordinar tres repos. Cloudflare Workers Builds y Render aceptan un `root directory`, así que el monorepo no complica el despliegue.

**Costo:** los permisos son por repositorio, no por carpeta. En un equipo de dos no es un problema; si crece, se separa.

**Descartado:** dos repos separados. Añade sincronización de versiones y PRs cruzados sin beneficio real hoy.

---

## 2. Controllers en lugar de Minimal APIs

**Decisión:** controladores (`[ApiController]`, `[Route]`) por módulo.

**Por qué:** la app tiene 7 módulos (tasks, reviews, documents, feedback, metrics, health, me). Los controllers dan un lugar obvio para validadores, autorización por rol y pruebas. El equipo ya trabaja con C# y el patrón es estándar.

**Descartado:** Minimal APIs. Son más breves, pero con 7 módulos y reglas de transición el archivo `Program.cs` se vuelve un inventario difícil de navegar. Si el equipo prefiere minimal APIs, se puede migrar módulo a módulo sin tocar el frontend.

---

## 3. Npgsql + Dapper

**Decisión:** `Npgsql` para la conexión y `Dapper` para mapear filas.

**Por qué:** las consultas de métricas son agregadas y específicas (`percentile_cont`, ventanas, conteos por semana). SQL explícito es más claro y fácil de optimizar que LINQ traducido. `DefaultTypeMap.MatchNamesWithUnderscores = true` mapea `display_name` → `DisplayName`.

**Descartado:** EF Core. Añade migraciones propias que competirían con las de Supabase y oculta el SQL que sí queremos controlar. Si en FASE 3 la búsqueda full-text se complica, se evalúa.

---

## 4. Validación del access token de Supabase

**Decisión (proyectos nuevos):** `Microsoft.AspNetCore.Authentication.JwtBearer` valida la firma contra el **JWKS** del proyecto (`{Supabase:Url}/auth/v1/.well-known/jwks.json`), con `ValidIssuer = {Supabase:Url}/auth/v1`, `ValidAudience = "authenticated"`, `MapInboundClaims = false` y algoritmos permitidos ES256/RS256. `SupabaseJwksConfigurationManager` descarga y cachea las claves 10 minutos; no se guarda `JwtSecret` en el backend.

**Por qué:** Supabase está migrando los proyectos nuevos a **JWT signing keys asimétricas**. El JWKS es público y permite validar sin distribuir un secreto simétrico. El claim `sub` es el UUID del usuario y se usa para buscar su perfil y rol en `public.profiles`. Las claves `sb_publishable_...` / `sb_secret_...` **no son JWT**: la publishable va en el navegador como `apikey`; la secret solo en el backend.

**Compatibilidad legacy:** `Supabase:JwtMode=secret` + `Supabase:JwtSecret` mantiene HS256 para proyectos que aún no tienen signing keys. No es la ruta recomendada para proyectos nuevos y se eliminará cuando Supabase complete la migración.

**Riesgo:** si el proyecto no tiene signing keys asimétricas o el JWKS no responde, la primera petición autenticada devuelve `401`. El log incluye la URL y el error. Las claves se cachean 10 minutos; tras rotar una signing key puede haber rechazos temporales hasta el refresco.

**No se usa** el claim `role` de Supabase (`authenticated`) como rol del equipo. El rol del equipo (`lead`, `desarrollador`, `practicante` histórico, `patron`) vive en `profiles` y se consulta en cada operación.

---

## 5. CRUD directo a Supabase y backend para lo complejo

**Decisión FASE 1:** las **tareas se leen** directo de Supabase con RLS, pero **se escriben solo por el backend C#** (`/api/tasks`). Los criterios siguen con escritura directa porque no tienen reglas de flujo.

**Por qué:** si `authenticated` conserva `INSERT/UPDATE/DELETE` sobre `tasks`, cualquier miembro puede saltarse WIP, transiciones y evidencia llamando a PostgREST. La validación en C# sería decorativa. La migración `20261212000500_tasks_backend_only.sql` revoca esas escrituras y deja solo `SELECT`; el backend usa la cadena de conexión Postgres con privilegios y autoriza por rol antes de escribir.

**Qué queda directo:** lectura del tablero, perfiles, criterios, documentos, acuerdos, feedback y revisiones (con las políticas de cada tabla). Las escrituras de tareas pasan por `TaskService`.

**Costo:** una llamada extra al backend al crear/editar/mover; el board no depende de ella para renderizar, así que el cold start de Render no bloquea la primera pintura.

**Tradeoff:** se desvía la matriz RLS original (que pedía escritura para lead/practicante) para que la regla de negocio sea real. Si se quisiera volver al CRUD directo, haría falta un trigger de WIP con `pg_advisory_xact_lock` y otro de transiciones, duplicando la lógica C#.

**Descartado:** todo el CRUD por el backend. Multiplica endpoints para tablas sin reglas de flujo; no se hizo.

---

## 6. RLS y privacidad del patrón

**Decisión:**
- `tasks`, `reviews`, `task_criteria`: sin acceso directo para `patron`.
- `patron_tasks()` y `patron_reviews()` son funciones `security definer` que devuelven solo columnas seguras y solo si el rol es `patron`.
- `documents`: el patrón lee directo solo `charter`, `decision`, `risk`.
- `agreements`: lectura para los tres roles.
- `feedback`: solo `from_id` y `to_id`; ni el lead ni el patrón.
- `profiles`: lectura para los tres; update propio sin cambiar `role`; el lead puede cambiar roles.

**Por qué:** el encargo dice "el patrón solo puede leer títulos sanitizados" y "reviews sin notas privadas". RLS es row-level: no puede ocultar `description`, `notes` ni `checklist` en una fila que permite leer. Las funciones `security definer` resuelven el problema de columnas y dejan el acceso directo cerrado.

**Interpretación:** el encargo también dice "lectura para todos los autenticados" para `tasks` y `reviews`. Esas dos frases se contradicen. Se prioriza la restricción específica del patrón (más segura) sobre la lectura amplia. Si el patrón necesita ver más, se amplía la función, no la tabla.

**`task_criteria`:** el patrón no la lee. No está en la lista explícita de lo que puede ver y los criterios revelan el detalle de la tarea.

**`feedback.private`:** se conserva el campo pedido, pero en v1 la política RLS ignora el valor: todo feedback es privado entre emisor y receptor. El campo queda reservado para una eventual compartición explícita.

**`profiles`:** no se permite `insert` a `authenticated`. Los perfiles los crea el trigger `handle_new_user` al insertar en `auth.users` (security definer). El primer lead se promueve con un `update` administrativo (ver README). Esto evita que alguien se autoasigne `lead` al registrarse.

---

## 7. Jobs programados: cron externo

**Decisión:** endpoint protegido por `X-Cron-Secret` + cron externo (cron-job.org, cada hora hábil) en FASE 2.

**Por qué:** Render Free suspende el proceso; Hangfire/Quartz dentro del proceso no corre mientras está dormido y añade una tabla y un dashboard que no queremos mantener. Un cron externo despierta el servicio y ejecuta el job.

**Costo:** el cron gratuito puede tener granularidad de 1 minuto y reintentos limitados; suficiente para SLA de 24 h. El endpoint debe ser idempotente y registrar cada ejecución.

**Descartado:** Hangfire (pesado para un job), Quartz (misma objeción), GitHub Actions cron (latencia y minutos).

---

## 8. Email: Resend

**Decisión:** Resend free (100/día) como SMTP de Supabase Auth desde ahora, y API HTTP en FASE 2 para notificaciones.

**Por qué:** API HTTP simple, buena entrega y SDK mínimo. SendGrid también sirve, pero su configuración inicial es más pesada. El volumen estimado (magic links y recordatorios de revisión) es bajo.

**Nota:** el dominio de envío debe verificarse (SPF/DKIM). El remitente de pruebas de Resend solo entrega al dueño de la cuenta; para el equipo hay que verificar un dominio. Guía: [`docs/resend-setup.md`](resend-setup.md).

---

## 9. Autenticación: magic link

**Decisión:** `signInWithOtp` con `emailRedirectTo` al callback de SvelteKit. Sin formulario de contraseña.

**Por qué:** menos superficie (no hay contraseñas que robar ni recuperar), encaja con comunicación asíncrona y con el perfil del equipo. El seed crea contraseñas solo como respaldo de pruebas.

**Riesgo:** depende del correo. Por eso Resend se configura como SMTP de Auth. El enlace "Generate link" del dashboard no sirve con PKCE: no tiene el verificador que guarda el navegador y el callback falla.

**Callback:** soporta `?code=` (PKCE de `@supabase/ssr`) y `?token_hash=&type=` (flujo de OTP). `next` se valida para evitar open redirect.

---

## 10. SvelteKit 3, Tailwind 4 y TypeScript

**Decisión:** SvelteKit 3.5.2, Svelte 5.60.2 (runes), Tailwind 4.3.5, TypeScript 6.0.3.

**Por qué SvelteKit 3:** es la versión estable actual. En Kit 3 la configuración se movió a `vite.config.ts` (`sveltekit({ adapter })`); **no** hay `svelte.config.js`. El adaptador es `@sveltejs/adapter-cloudflare` 10.

**Por qué TS 6.0.3 y no 7.0.2:** `svelte-check@4.8.0` declara peer `^5.0.0 || ^6.0.0 || ^7.1.0`. 7.0.2 no cumple y `npm install` falla con ERESOLVE. Se subirá a 7.1 cuando exista.

**Tailwind 4:** plugin `@tailwindcss/vite` y `@import 'tailwindcss'` en `app.css`. Sin `tailwind.config.js`. Los tokens del tema están en `@theme`.

**Cambio en FASE 1:** primero se usó **Fluent UI para Svelte** (`fluentui-svelte@0.8.3`), pero el rediseño posterior pidió **DaisyUI 5**. Se retiró Fluent para evitar dos sistemas visuales y se migraron diálogos, formularios, badges, menús y alertas a DaisyUI. Tailwind sigue gobernando layout, espaciado y utilidades; el tema de marca vive en `@plugin 'daisyui/theme'`. Ver §20.

**Descartado:** shadcn-svelte y Skeleton. DaisyUI cubre el caso con menos piezas y un tema configurable sin dependencias de React.

---

## 11. `blocked` como columna

**Decisión:** la app tiene 7 columnas (Bandeja, Backlog, Listo, En curso, Bloqueado, En revisión, Hecho) y `blocked` es una de ellas, porque el modelo de datos pedido define `status = 'blocked'`.

**Por qué:** el encargo de la app es explícito. En el diseño de proceso anterior se recomendó "bloqueado" como bandera para no inflar el tablero; aquí se mantiene la columna por consistencia con el estado y con el seed.

**Mitigación:** la columna muestra la razón y los días bloqueados; no es una columna de "espera" pasiva. En FASE 1 se añade un badge de SLA y un filtro para ver solo bloqueos.

---

## 12. WIP: contradicción pendiente

El encargo pide "máximo 2 tareas `in_progress` por lead, 1 por practicante" (hasta 3 en total), pero el tablero de proceso define "En curso máx 2 (1 por persona)". No son compatibles.

**Decisión:** se implementa el **pedido literal** de la app: 2 para `lead`, 1 para `practicante` (máximo 3). Está en `TaskService.MaxWip` y la UI muestra "2/2" o "1/1" por persona. Es una decisión reversible: cambiar la constante a 1 para el lead deja el tablero en 1+1.

**Por qué:** el encargo de la app es el contrato vigente y el usuario pidió avanzar FASE 1 sin responder la pregunta. Se documenta la tensión con el proceso: 1+1 sigue siendo la recomendación para proteger el hiperfoco; 2+1 es el límite que el usuario pidió explícitamente.

**Seguimiento:** si el lead siente que 2 simultáneas alimentan el hiperfoco, se acuerda bajar a 1+1 en la reunión quincenal y se cambia solo la constante.

---

## 13. Seed de usuarios en `auth.users`

**Decisión:** el seed inserta dos usuarios directamente en `auth.users` y `auth.identities`, con UUID fijos, y crea perfiles/tareas.

**Por qué:** permite un entorno reproducible sin pasos manuales. La alternativa (crear usuarios a mano y luego correr un seed que los busque por email) es más frágil.

**Riesgo:** el esquema `auth` es interno de Supabase y puede cambiar. Si el insert falla, el README indica crear los usuarios desde el dashboard y ejecutar solo los datos. Nunca se ejecuta el seed en producción con usuarios reales sin revisar los emails.

**Seguridad:** los emails `.local` no reciben correo. Las contraseñas `FlowDesk123!` son solo para pruebas locales; no se usan en la UI. Cambiar antes de cualquier despliegue real.

---

## 14. Realtime

**Decisión:** publicar `tasks` y `reviews` en `supabase_realtime` desde la migración, con comprobación de duplicados.

**Por qué:** la FASE 1 necesita que el tablero refleje el movimiento del otro usuario. Publicar solo las tablas necesarias reduce ruido y costo.

**No se publica** `feedback` ni `profiles`: no hay caso de uso en vivo y la privacidad manda.

---

## 15. Hosting y costo

| Pieza | Proveedor | Límite free | Riesgo |
|---|---|---|---|
| Frontend | Cloudflare Workers (Static Assets) | 100k requests/día, ancho de banda generoso | Bajo |
| Backend | Render | 750 h/mes, duerme a los 15 min | Cold start 30–60 s |
| DB/Auth | Supabase | 500 MB, 50k MAU, pausa por inactividad | Proyecto pausado si no hay uso |
| Email | Resend | 100/día | Suficiente |

**Por qué no Vercel/Netlify para el frontend:** Cloudflare Workers con Static Assets no tiene cold start para el shell y el adaptador oficial de SvelteKit funciona bien. **Por qué no Fly.io:** Render con Docker es más simple para un equipo de dos y el cold start es aceptable porque el tablero no depende del backend para renderizar.

**Supabase pausa proyectos free** tras una semana sin actividad. Para un equipo que trabaja a diario no debería pasar; si pasa, se reactiva desde el dashboard.

---

## 16. Riesgos abiertos

| Riesgo | Impacto | Mitigación |
|---|---|---|
| Proyecto sin signing keys asimétricas | El backend (modo `jwks`) rechaza los tokens | Activar una signing key ES256/RS256 en Supabase o usar `JwtMode=secret` como puente legacy. |
| Escritura directa salta validaciones | Datos inconsistentes (WIP, transiciones) | Migración 0005: `authenticated` solo lee `tasks`; el backend escribe y valida. |
| WIP contradictorio | Regla ambigua | Resuelto: 2 lead + 1 practicante, configurable. 1+1 sigue recomendado para el proceso. |
| Duplicar criterios al editar | Filas repetidas | El detalle agrega/actualiza/borra por id; si falla una operación, muestra el error y no cierra. |
| Seed `auth.users` frágil | No se pueden crear usuarios | Crear desde dashboard; seed solo de datos. |
| Cold start de Render | `/api/me` tarda | Llamada no bloqueante + reintento en UI. |
| Proyecto Supabase pausado | App caída | Reactivar en dashboard; considerar uptime ping (no vigilancia de personas). |

---

## 17. Decisiones de FASE 1 (resueltas)

1. **WIP:** 2 lead + 1 practicante, en `TaskService.MaxWip`; la UI lo refleja. 1+1 queda como recomendación de proceso.
2. **Transiciones:** backend C# (`POST /api/tasks/{id}/transition`) y escritura de tareas solo por backend; no hay RPC de Postgres para el flujo.
3. **Drag & drop:** HTML5 nativo en el tablero (ratón) + cambio de estado en el diálogo de detalle (teclado). No se añadió `svelte-dnd-action`.
4. **Patrón:** sigue sin ver el detalle; `patron_tasks()` devuelve solo columnas seguras.

---

## 18. Cloudflare Workers en lugar de Pages

> **Actualización (2026-12-15):** esta decisión pasó por Cloudflare Pages (§32) y terminó en **Netlify**; ver §33.

**Decisión:** desplegar el frontend como **Cloudflare Worker con Static Assets** usando `@sveltejs/adapter-cloudflare@10`.

**Por qué:** el encargo pedía Pages, pero el adaptador estable actual (10.0.0) usa el plugin oficial de Cloudflare para Vite y genera `.cloudflare/output/v1/workers/default/` con un Worker + assets. La carpeta `.svelte-kit/cloudflare` y el flujo `wrangler pages deploy` corresponden al adaptador 9. Forzar Pages obligaría a fijar una versión anterior del adaptador y renunciar a la versión estable.

**Costo/operación:** Workers Free incluye 100k requests/día y Static Assets; para un equipo de dos sobra. El deploy se hace con Cloudflare Workers Builds (Git) o la CLI actual (`cf deploy`), no con la integración de Pages.

**Riesgo/alternativa:** si el patrón exige Pages por política, se fija `@sveltejs/adapter-cloudflare@9` y se documenta como deuda. No se mezclan ambos flujos.

## 19. Verificación local

**FASE 0 y FASE 1:** `npm run check` en 0 errores/0 advertencias, `npm run build` del frontend correcto con `adapter-cloudflare@10` y `daisyui@5.8.3`, y `dotnet build -c Release` del backend en 0 errores/0 warnings.

**Verificación parcial:** migraciones 0001–0006 aplicadas a Supabase, login por contraseña, tablero, revisiones y documentación contra datos reales. No se auditó RLS fila por fila, no se probó el magic link/Realtime con dos usuarios y el despliegue Render/Cloudflare sigue pendiente.

**QA visual del rediseño:** capturas en `docs/screenshots/` (login, tablero, alta y detalle) tomadas con Edge headless a 1600×1000 sobre el servidor de desarrollo. Se verificó que los modales abren, el tablero renderiza las columnas y las tarjetas; la revisión de contraste a 1366/1440 px sigue en el checklist.

## 20. DaisyUI 5 y tema de marca

**Decisión:** `daisyui@5.8.3` sobre Tailwind 4, sin provider global. El tema `flowdesk` se declara en `frontend/src/app.css` con `@plugin 'daisyui' { themes: false; }` y `@plugin 'daisyui/theme'`.

**Paleta actual (14/12/2026):** modo claro sobre blanco `#FFFFFF` (`base-100`; `base-200 #F7F7F8`, `base-300 #E5E7EB`, texto `#1F2937`). Primario dark raspberry `#89023E`; secundario deep space blue `#18314F`; acento amber gold `#FFBE0B`; success jungle green `#04A777`. Los semánticos usan la misma familia: info `#8338EC`, warning `#FFBE0B`, error `#89023E`. Las cabeceras `.atlas-hero`, el navbar y la cara izquierda del login conservan el gradiente azul profundo → vino con texto claro. No se usan neones.

**Por qué:** el usuario pidió DaisyUI explícitamente y una identidad basada en esos dos colores. DaisyUI permite un tema completo (botones, campos, tablas, modales, badges, alertas) sin sumar un sistema de componentes pesado, y se integra con Tailwind 4 mediante plugin.

**Animaciones:** `rise-in`, `fade-in`, `scale-in`, `.stagger` (delays de 40 ms por hijo) y `.card-lift` con `cubic-bezier` de entrada/salida suave. Todo se desactiva con `prefers-reduced-motion`.

**Historial:** la FASE 1 se construyó con `fluentui-svelte@0.8.3`; el rediseño posterior lo retiró para no mezclar dos sistemas. Los diálogos Fluent se reemplazaron por `<dialog class="modal">` nativo de DaisyUI, con `showModal()`/`close()`.

**Riesgo:** DaisyUI 5 exige Tailwind 4; no bajar Tailwind sin revisar compatibilidad. Fijar la versión y revisar el changelog antes de actualizar.

## 21. Drag & drop propio

**Decisión:** HTML5 DnD en `TaskCard`/`BoardColumn` y cambio de estado accesible desde el diálogo de detalle.

**Por qué:** `svelte-dnd-action` no estaba instalada y añadir otra dependencia para mover tarjetas entre 6 columnas no se justifica; el DnD nativo es suficiente para ratón. La accesibilidad por teclado se cubre abriendo el detalle con Enter/Espacio y eligiendo estado en el `<select>` de DaisyUI.

**Limitación:** el DnD nativo no funciona en pantallas táctiles antiguas; el detalle sigue siendo la vía universal. No hay auto-scroll durante el arrastre.

## 22. Cierre de FASE 1

Checklist verificable: `docs/checklist-fase-1.md`. Criterios: crear/editar/mover/archivar, WIP, evidencia, bloqueo con motivo, filtros, Realtime y tablero usable con teclado. La prueba contra Supabase real queda pendiente por falta de credenciales.

## 23. Verificación pendiente de FASE 1

1. Aplicar `20261212000400_tasks_evidence.sql` y `20261212000500_tasks_backend_only.sql` en Supabase.
2. Confirmar que `authenticated` ya no puede `insert/update/delete` en `tasks` (probar con PostgREST).
3. Probar el flujo completo con dos navegadores: crear, mover, bloquear, aprobar y archivar.
4. Verificar Realtime con dos sesiones.
5. Probar teclado: Tab, Enter, Escape y foco visible en diálogos.
6. Confirmar que el practicante puede editar criterios pero no borrarlos (política de `task_criteria`).

## 24. Login por contraseña solo en desarrollo

**Decisión:** mantener el magic link como login principal y añadir un formulario de email/contraseña visible únicamente cuando `DEV_PASSWORD_LOGIN=true` **y** SvelteKit está en modo `dev`.

**Por qué:** permite probar la app sin depender de un dominio verificado, Resend o del límite de correos de Supabase. El magic link sigue siendo el flujo de producción y no se debilita: el build de Cloudflare Workers no muestra el formulario.

**Implementación:** `src/env.ts` declara `DEV_PASSWORD_LOGIN` como variable privada y no estática; `src/routes/login/+page.server.ts` expone la acción nombrada `password` y valida con `locals.supabase.auth.signInWithPassword`. El doble candado `dev && DEV_PASSWORD_LOGIN` evita que un build de producción lo habilite por error.

**Riesgo/alternativa:** si se filtra una contraseña, el atacante sigue necesitando una cuenta válida y el proveedor Email habilitado; no hay registro público. Para producción, `DEV_PASSWORD_LOGIN=false` y, si se quiere, eliminar el formulario en una limpieza futura.

**Seguridad operativa:** el 12/12/2026 se detectó que `.env.example` contenía la secret key y la contraseña real de la base. Se reemplazaron por placeholders, pero **ambas credenciales deben rotarse**; la contraseña de Postgres también apareció en un log de health antes de sanearlo.

## 25. Módulos de revisiones y documentación (adelanto FASE 2/3)

**Decisión:** construir ya las pantallas de revisiones y documentación sobre las tablas `reviews` y `documents` de la FASE 0, sin esperar a cerrar la FASE 1. La migración `20261212000600_kinds_reviews_docs.sql` añade `code`, `review_type`, `artifact_name`, `complexity` y `result` a `reviews`, y `code` a `documents`.

**Revisiones:** las plantillas se derivaron del Excel de referencia del equipo (`GRP Administrativo-Revisión por par de análisis-20260526.xlsx`): 8 tipos de revisión y 66 puntos destilados de las 82 filas. El checklist guarda `si`/`no`/`na` + observación por punto; `result` es independiente de `status`: `accepted`/`rejected`/`partial`/`pending`. `Aceptar` y `Rechazar` actualizan ambos campos. El PR sigue en GitHub; esta app solo registra el enlace y el resultado.

**Documentación:** lista, búsqueda con `tsvector`, filtros y editor Markdown con preview. Tipos `adr`, `runbook`, `charter`, `decision`, `risk`, `other`; plantillas para ADR/runbook/risk. No hay WYSIWYG ni HTML crudo. Los códigos son `DOC-00N`.

**Por qué:** el patrón y el equipo necesitan ver el estado de las revisiones y la memoria escrita ahora, no al final del proyecto. La UI es directa (tabla/lista, no dashboard) y el costo de mantenimiento es bajo porque reutiliza las tablas existentes y RLS.

**Riesgo:** el módulo de revisiones no reemplaza GitHub; no hay sincronización automática de PRs ni SLA por email todavía. La tabla `reviews` es de solo lectura/escritura para el equipo; el patrón no la ve.

## 26. Identidad tipográfica, iconografía y layout del tablero

**Decisión:** Alata (Google Fonts) reemplaza a Inter; Phosphor Icons reemplaza los SVG sueltos. El tablero usa 6 columnas y `border-4` en las tarjetas.

**Por qué:** Alata da una voz más humana y menos "dashboard genérico" sin perder legibilidad; Phosphor cubre tablero, revisiones, documentación y acciones con un peso visual consistente. Las 6 columnas caben completas en 1600 px; en pantallas menores el tablero hace scroll horizontal y el sidebar se colapsa.

**Accesibilidad:** los iconos decorativos llevan `aria-hidden`; los botones conservan `aria-label`; el foco visible y los diálogos nativos se mantienen. El drag & drop tiene alternativa por teclado en el detalle.

## 27. Métricas, acuerdos y feedback (FASE 4/5)

**Decisión:** los agregados de métricas viven en el backend C# (`GET /api/metrics`, caché de 5 min) y se sirven con dos vistas: equipo y patrón. Los acuerdos se archivan con `archived_at` en lugar de borrarse. El feedback SBI usa RLS de participantes y la migración 0008 exige que emisor/receptor sean `lead`/`practicante`.

**Por qué métricas en backend:** el frontend necesitaría leer todas las tareas (incluidas columnas que el patrón no debe ver) para calcularlas; el backend agrega con la conexión Postgres y devuelve solo los números. El patrón recibe un DTO sin `blockedTasks`, `wipByOwner` ni detalle de tareas. La caché de 5 minutos evita golpear la base en cada visita.

**Por qué archivar acuerdos:** un acuerdo que deja de aplicar conserva valor histórico; borrarlo rompe la trazabilidad. El equipo puede archivar (`archived_at`), solo `lead` puede borrar. La lista muestra solo vigentes.

**Por qué feedback team-only:** el patrón no participa en el feedback interno y no debe leerlo ni aunque sea receptor. La RLS combina participación (`from_id`/`to_id`) con rol `lead`/`practicante`. No hay `DELETE` desde la app.

**CSV:** `/api/metrics/export.csv` es solo `lead`; el patrón no descarga datos crudos. El CSV incluye la serie de throughput y los agregados, no feedback.

**Capturas:** `docs/screenshots/metricas.png`, `acuerdos.png`, `feedback.png`. Verificación: `dotnet build` 0 errores; `npm run check` 0 errores/14 warnings; `npm run build` correcto; migraciones 0007/0008 aplicadas; altas/lecturas de acuerdos y feedback probadas con JWT real y filas de prueba limpiadas.

**Riesgo:** el cálculo de cycle time usa `done_at - started_at`; una tarea sin `started_at` no entra. El SLA de revisiones cuenta solo las que tienen `completed_at`. La vista del patrón no está probada con una cuenta `patron` real todavía.

## 28. Módulos de proyecto y navbar (2026-12-14)

**Decisión:** añadir módulos de gobernanza inspirados en las plantillas SIDIENE / ISO/IEC 29110: requisitos/historias (`requirements`, `HU-`), riesgos (`risks`, `RSK-`), decisiones (`decisions`, `DEC-`) y una guía de módulos. La sidebar se reemplaza por una navbar superior (`Navbar.svelte`).

**Por qué estos módulos:** el material revisado del proyecto (Plan de Mejora, Análisis de caso, Historias de Usuario, Riesgos, Visión, Sustento y Reportes de avance) describe artefactos que antes vivían dispersos en Word/Excel. Tenerlos en la misma app evita mantener dos sistemas y permite trazar cada requisito, riesgo, decisión, reporte o incidencia contra una tarea del tablero mediante `task_id`.

**Por qué escritura directa con RLS:** ninguno de estos módulos tiene reglas de flujo que requieran el backend C#; son CRUD con permisos por rol. Se reutiliza `current_profile_role()` y el patrón de acuerdos/documentos: `lead`/`desarrollador`/`practicante` escriben, `patron` lee, solo `lead` borra.

**Por qué navbar:** el equipo trabaja en laptops y el menú superior aprovecha mejor el ancho para el tablero de seis columnas; además agrupa Proyecto y Equipo en dos menús sin alargar la barra. En móvil se usa un desplegable.

**Códigos:** `HU-00N`, `RSK-00N`, `DEC-00N`, asignados por secuencia y trigger en Postgres. Riesgos calcula `magnitud = probabilidad × impacto` y prioridad por umbral (≥70 alta, ≥40 media, resto baja).

**Verificación:** migraciones 0009/0010 aplicadas; altas/bajas PostgREST en las tablas de proyecto (201/204, datos de prueba limpiados); alta de requisito desde la UI probada; `npm run check` 0 errores/14 warnings; `npm run build` correcto; capturas locales `rework-*.png`.

**Riesgo:** los módulos no tienen todavía historial de versiones por fila ni adjuntos; el vínculo con tareas es opcional y no se sincroniza automáticamente.

## 29. Rediseño de UX y retiro de reportes/incidencias (2026-12-14)

**Decisión:** retirar Reportes de avance e Incidencias (migración `20261214001100_developer_role_and_cleanup.sql`), incorporar el rol `desarrollador` (se conserva `practicante` como alias de datos), cambiar la navbar al color primario, reemplazar la sidebar por navbar, añadir mascota Flo, tooltips, guía de módulos, skeletons y estados de error con tono amable sin rojo. El error del tema usa terracota apagada y los avisos usan `alert-warning`.

**Por qué:** el usuario pidió menos ruido visual y un sistema de trabajo sostenible para su perfil neurodivergente: los errores no deben sonar a alarma, la navegación debe estar siempre a la vista y cada módulo debe explicar su propósito. Reportes de avance e incidencias duplicaban información que ya vive en el tablero y en la documentación; se eliminan para reducir mantenimiento.

**Verificación:** migración 0011 aplicada; `profiles` con `Gamaliel (lead)`, `Desarrollador` y `armentaperezgamaliel` como lead; RLS revisada con psql (28 políticas actualizadas a `desarrollador`); tabs con hrefs `/project/requirements`, `/project/risks`, `/project/decisions`, `/project/guide`; `npm run check` 0 errores/14 warnings; `npm run build` correcto; capturas `rework-*.png`.

**Pendiente:** una cuenta auth nueva para el desarrollador (hoy se renombró `leadbackend@flowdesk.local`); rotar credenciales de Supabase que aparecieron en logs; actualizar docs/checklists que aún mencionan `practicante` como rol activo.

## 30. Atlas modular: del canvas al código (2026-12-14)

**Decisión:** tras un exploratorio en Superdesign (`superdesign`), el usuario eligió una mezcla con más fuerza del “Banco de trabajo modular” y pidió aplicarla directamente al proyecto. Se adoptó como dirección **Atlas modular**:

- Cabecera plana `.atlas-hero` (gradiente azul profundo → vino), sin círculos decorativos; las métricas (en curso, bloqueos, revisión) van como franja con divisores dentro del hero del tablero.
- Paneles con borde de 1 px (`border-base-300`), sin sombras fuertes; las columnas del tablero mantienen borde de 4 px y las tarjetas no tienen bordes de color.
- Login de dos caras: presentación en `bg-primary`, formulario en `bg-base-100`; sin blobs.
- Estadísticas de revisiones, documentación y métricas como franjas con divisores; enlaces e iconos sobre el hero oscuro usan `accent` (`#FFBE0B`), y en el lienzo blanco usan `primary` (`#89023E`) para contraste.
- Listas principales ensanchadas a `max-w-[110rem]` y navbar sticky en `bg-primary` como punto de orientación.

**Por qué:** mantiene la identidad de la marca (Alata, azul profundo, vino y ámbar) pero baja el ruido visual; el usuario pidió que el rediseño se aplicara al flujo real, no solo al canvas. Se evita duplicar un design system: todo sigue viviendo en `frontend/src/app.css` y los componentes DaisyUI.

**Descartado:** mantener la maqueta solo en Superdesign; el equipo no tenía créditos de IA y el híbrido se había importado a mano. También se descartó aplicar `bg-neutral` con blobs a las cabeceras (se unificó en `.atlas-hero`).

**Verificación:** `npm run check` 0 errores / 14 warnings (precedentes en formularios); `npm run build` correcto; API local `/health` 200; capturas reales de login, tablero, revisiones, documentación, requisitos, guía, métricas y feedback en `.superdesign/tmp/atlas-*.png` a 1600×1000.

**Pendiente:** revisar contraste de textos apagados y estados vacíos en 1366/1440 px; unificar las cabeceras de detalle/alta si se quiere una métrica visual aún más estricta; rotar credenciales de Supabase.

## 31. Columna Pendiente en el tablero (2026-12-14)

**Decisión:** `pending` sigue siendo un booleano en `tasks` (migración 0012), pero el tablero lo presenta como séptima columna, a la izquierda de Bandeja. Las tarjetas con `pending = true` se agrupan ahí y se ocultan de su columna de estado hasta que se desmarca la casilla; al desmarcarla vuelven a su estado subyacente. El orden queda: Pendiente, Bandeja, Listo, En curso, Bloqueado, En revisión, Hecho.

**Por qué:** el usuario ya había pedido el campo «pendiente»; convertirlo en una columna visible da una lectura inmediata de lo que está en espera sin duplicar la tarjeta ni crear un estado de flujo nuevo. Mantener el booleano evita romper transiciones, WIP y métricas existentes. Las métricas de WIP, bloqueos y revisión excluyen las tarjetas pendientes.

**Verificación:** `npm run check` 0 errores / 18 warnings; `npm run build` correcto; `dotnet build -c Release` 0 errores; la prueba UI movió FT-023 de Listo a Pendiente y la devolvió a Listo; la API quedó respondiendo `/health` 200.

## 32. Frontend solo en Cloudflare Pages mediante GitHub Actions (2026-12-15)

**Decisión:** el frontend se despliega únicamente en **Cloudflare Pages**. Se conserva `@sveltejs/adapter-cloudflare@8.0.4` (rama 8.x, compatible con `pages_build_output_dir`) y se añade `frontend/wrangler.toml` con la salida `.svelte-kit/cloudflare`. El workflow `.github/workflows/deploy-frontend-pages.yml` construye y publica en cada push a `main` que toque `frontend/**`.

**Por qué:** el usuario pidió subir solo el frontend a Cloudflare Pages y preparar el proyecto para GitHub Actions. El adaptador 10.x ya no genera el formato Pages; el 8.0.4 sí produce `_worker.js` y `_routes.json`. El backend sigue en Render y no se despliega desde este workflow.

**Operación:** crear el proyecto `kanbea` en Pages (una vez), configurar secretos `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, `PUBLIC_SUPABASE_URL`, `PUBLIC_SUPABASE_PUBLISHABLE_KEY` y `PUBLIC_API_URL`, y ejecutar `wrangler pages deploy .svelte-kit/cloudflare --project-name=kanbea --branch=main`. Requiere añadir `https://kanbea.pages.dev` y `/auth/callback` en Supabase y `Cors__AllowedOrigins__0` en Render.

**Verificación:** `npm run build` genera `.svelte-kit/cloudflare` con `_worker.js` y `_routes.json`; `npm run check` en 0 errores; el comando de `wrangler pages deploy` valida la configuración y solo falla sin credenciales reales (comprobado con token inválido).

## 33. Frontend en Netlify (2026-12-15)

**Decisión:** el frontend se despliega en **Netlify** con Git integration. Se usa `@sveltejs/adapter-netlify@7.1.1` y el `netlify.toml` de la raíz fija `base = "frontend"`, `command = "npm run build"`, `publish = "build"` y `NODE_VERSION = "22"`. Se retiraron `@sveltejs/adapter-cloudflare`, `wrangler`, `cf`, `frontend/wrangler.toml` y el workflow `.github/workflows/deploy-frontend-pages.yml`.

**Por qué:** el intento de Pages con Git integration falló por el token de Cloudflare (`Authentication error [code: 10000]`) y el usuario eligió Netlify como alternativa más simple. Netlify construye desde GitHub sin secretos de deploy ni GitHub Actions; solo necesita las variables públicas de build.

**Operación:** conectar el repo en Netlify (los campos se leen de `netlify.toml`), configurar `PUBLIC_SUPABASE_URL`, `PUBLIC_SUPABASE_PUBLISHABLE_KEY` y `PUBLIC_API_URL`, y actualizar en Supabase `Site URL`/`Redirect URLs` y en Render `Cors__AllowedOrigins__0` con el dominio `*.netlify.app`.

**Verificación:** `npm run check` 0 errores / 18 warnings; `npm run build` termina con `Using @sveltejs/adapter-netlify` y genera `frontend/build/` y `frontend/.netlify/v1/` (`config.json` y funciones SSR). El despliegue real queda pendiente de conectar el repositorio en Netlify.
