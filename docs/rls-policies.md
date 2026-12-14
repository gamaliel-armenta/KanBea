# Políticas RLS · FlowDesk

Documento de referencia de la seguridad a nivel de fila. Debe leerse junto con `supabase/migrations/20261212000300_rls.sql`.

## Modelo de confianza

| Actor | Cómo se autentica | Qué puede hacer |
|---|---|---|
| `anon` | Sin sesión | Nada. No tiene privilegios sobre las tablas. |
| `authenticated` | JWT de Supabase | Lo que permitan las políticas según su fila en `profiles`. |
| `service_role` | Secret key del backend (`sb_secret_...` / `service_role` legacy) | Bypassa RLS. Solo para métricas, jobs y tareas administrativas. **Nunca** en el navegador. |

El claim `role` del JWT de Supabase vale `authenticated` para todos. **No** es el rol del equipo. El rol del equipo (`lead`, `desarrollador`, `practicante` como alias histórico, `patron`) se lee de `public.profiles` mediante `public.current_profile_role()`, una función `security definer` que evita recursión de RLS.

## Matriz de acceso

Leyenda: ✅ permitido · ❌ denegado · 👁 solo columnas seguras vía función · 🔒 solo participantes.

| Tabla | lead | desarrollador | patrón | Notas |
|---|---|---|---|---|
| `profiles` | SELECT, UPDATE (incl. role) | SELECT, UPDATE propio (sin role) | SELECT | Sin INSERT/DELETE para `authenticated`. |
| `tasks` | SELECT | SELECT | ❌ directo; 👁 `patron_tasks()` | Escritura solo por backend C# desde FASE 1. El patrón no ve descripción, PR ni motivo de bloqueo. |
| `task_criteria` | SELECT/INSERT/UPDATE/DELETE | SELECT/INSERT/UPDATE | ❌ | Los criterios revelan detalle; no están en la lista del patrón. |
| `reviews` | SELECT/INSERT/UPDATE/DELETE | SELECT/INSERT/UPDATE | ❌ directo; 👁 `patron_reviews()` | El patrón no ve `notes` ni `checklist`. |
| `documents` | SELECT/INSERT/UPDATE/DELETE | SELECT/INSERT/UPDATE | SELECT solo `charter`, `decision`, `risk` | El patrón no ve ADR, runbook ni `other`. |
| `agreements` | SELECT/INSERT/UPDATE/DELETE | SELECT/INSERT/UPDATE | SELECT | Acuerdos visibles para el patrón; `archived_at` conserva historial. |
| `feedback` | 🔒 solo si es `from_id` o `to_id` | 🔒 solo si es `from_id` o `to_id` | ❌ | El patrón no lee feedback ni aunque sea receptor (migración 0008). |
| `requirements` | SELECT/INSERT/UPDATE/DELETE | SELECT/INSERT/UPDATE | SELECT | Código `HU-00N`; escrita directa con RLS desde la migración 0009. |
| `risks` | SELECT/INSERT/UPDATE/DELETE | SELECT/INSERT/UPDATE | SELECT | Código `RSK-00N`; magnitud y prioridad generadas. |
| `decisions` | SELECT/INSERT/UPDATE/DELETE | SELECT/INSERT/UPDATE | SELECT | Código `DEC-00N`; decisión y contexto completos. |

`progress_reports` e `incidents` se retiraron en `20261214001100_developer_role_and_cleanup.sql`; la guía de módulos no tiene tabla.

## Políticas por tabla

### `profiles`

| Política | Operación | Expresión | Justificación |
|---|---|---|---|
| `profiles_select_team` | SELECT | `current_profile_role() in ('lead','practicante','desarrollador','patron')` | El equipo necesita nombres y roles. |
| `profiles_update_self` | UPDATE | `using (id = auth.uid())` · `with check (id = auth.uid() and role = current_profile_role())` | Cada quien edita su nombre; **no** su rol. |
| `profiles_update_lead` | UPDATE | `using (current_profile_role() = 'lead')` · `with check (current_profile_role() = 'lead')` | El lead administra roles. |

`INSERT` y `DELETE` no tienen política: quedan denegados para `authenticated`. El perfil nace del trigger `handle_new_user` (security definer) al crear el usuario en `auth.users`.

**Privilegios de columna:** `SELECT` completo; `UPDATE (display_name, role)`. Un desarrollador o practicante que intente `update profiles set role='lead'` falla por el `WITH CHECK` de `profiles_update_self`, aunque tenga privilegio sobre la columna.

### `tasks`

| Política | Operación | Expresión |
|---|---|---|
| `tasks_select_team` | SELECT | `current_profile_role() in ('lead','practicante','desarrollador')` |
| `tasks_insert_team` | INSERT | Sin privilegio para `authenticated` desde la migración 0005. |
| `tasks_update_team` | UPDATE | Sin privilegio para `authenticated` desde la migración 0005. |
| `tasks_delete_lead` | DELETE | Sin privilegio para `authenticated` desde la migración 0005. |

**FASE 1: escritura solo por backend.** `20261212000500_tasks_backend_only.sql` revoca `INSERT/UPDATE/DELETE` y el uso de la secuencia a `authenticated`; deja `SELECT`. El backend usa `service_role` y `TaskService` valida rol, WIP, transición, evidencia y motivo de bloqueo. Las políticas de escritura anteriores quedan en la migración 0003 pero **no se pueden ejercer** sin privilegio; se conservan como documentación del diseño inicial.

**Privilegios efectivos para `authenticated`:** solo `SELECT` en `tasks`. `service_role` conserva `SELECT/INSERT/UPDATE/DELETE` y uso de `task_code_seq`.

**Invariantes en base de datos (independientes de RLS):**
- `status = 'blocked'` exige `blocked_reason` no vacío.
- `status = 'done'` exige `pr_url` o `evidence` no vacíos (migración 0004).
- Trigger `tasks_before_update`: al cambiar de estado actualiza `moved_at`; al entrar a `in_progress` rellena `started_at`; al entrar a `blocked` rellena `blocked_since`; al salir de `blocked` limpia `blocked_since` y `blocked_reason`; al entrar a `done` rellena `done_at`; al salir de `done` lo limpia.
- Trigger `tasks_before_insert`: inicializa `moved_at`, `started_at` y `blocked_since` si la tarea nace en esos estados.

**WIP:** no está en RLS ni en un trigger. `TaskService` lo valida con un conteo por `owner_id`; el límite es 2 lead + 1 desarrollador/practicante. Es una regla de aplicación, no una garantía de base de datos; el backend es el único que escribe tareas desde la migración 0005.

### `task_criteria`

| Política | Operación | Expresión |
|---|---|---|
| `task_criteria_select_team` | SELECT | lead/desarrollador/practicante |
| `task_criteria_insert_team` | INSERT | lead/desarrollador/practicante |
| `task_criteria_update_team` | UPDATE | lead/desarrollador/practicante |
| `task_criteria_delete_lead` | DELETE | lead |

**Privilegios de columna:** `INSERT (task_id, text, checked, sort_order)`, `UPDATE (text, checked, sort_order)`. `id` y `created_at` no se pueden fijar desde el cliente.

### `reviews`

| Política | Operación | Expresión |
|---|---|---|
| `reviews_select_team` | SELECT | lead/desarrollador/practicante |
| `reviews_insert_team` | INSERT | `with check (requested_by = auth.uid() and reviewer_id <> requested_by)` |
| `reviews_update_team` | UPDATE | lead/desarrollador/practicante |
| `reviews_delete_lead` | DELETE | lead |

**Privilegios de columna:**
- `INSERT (task_id, pr_url, reviewer_id, status, checklist, notes)`; `requested_by` tiene `default auth.uid()` y no se puede falsificar.
- `UPDATE (status, completed_at, checklist, notes, pr_url)`; no se puede cambiar `requested_by` ni `reviewer_id`.
- Migración 0006: añade `code` (`RXP-00N`), `review_type`, `artifact_name`, `complexity` y `result` (`pending`/`accepted`/`rejected`/`partial`); las políticas de tabla no cambian.
- Trigger `reviews_before_write`: al pasar a `approved` o `changes_requested` rellena `completed_at`; al volver a `pending`/`in_progress` lo limpia.

**SLA:** el cálculo de vencimiento (24 h hábiles) es de FASE 2 y vive en el backend; no se almacena en la tabla.

### `documents`

| Política | Operación | Expresión |
|---|---|---|
| `documents_select_team_or_patron` | SELECT | lead/desarrollador/practicante **o** (`patron` y `type in ('charter','decision','risk')`) |
| `documents_insert_team` | INSERT | lead/desarrollador/practicante |
| `documents_update_team` | UPDATE | lead/desarrollador/practicante |
| `documents_delete_lead` | DELETE | lead |

**Privilegios de columna:** `INSERT (type, title, body_md, status, owner_id)`, `UPDATE (type, title, body_md, status, owner_id)`. `created_at` y `updated_at` son del sistema.

La búsqueda full-text usa `search_vector` (generada, `tsvector` en español) con índice GIN. Se añadió en FASE 0 para no re-migrar en FASE 3.

### `agreements`

| Política | Operación | Expresión |
|---|---|---|
| `agreements_select_team` | SELECT | lead/desarrollador/practicante/patron |
| `agreements_insert_team` | INSERT | lead/desarrollador/practicante |
| `agreements_update_team` | UPDATE | lead/desarrollador/practicante |
| `agreements_delete_lead` | DELETE | lead |

**Privilegios de columna:** `INSERT (text, category, pinned)`, `UPDATE (text, category, pinned, archived_at)`. `created_by` tiene `default auth.uid()`. El archivado (`archived_at`) evita borrar historia; el `DELETE` sigue siendo solo `lead`.

### `feedback`

| Política | Operación | Expresión |
|---|---|---|
| `feedback_select_participants` | SELECT | `(from_id = auth.uid() or to_id = auth.uid()) and current_profile_role() in ('lead','practicante','desarrollador')` |
| `feedback_insert_sender` | INSERT | `with check (from_id = auth.uid() and current_profile_role() in ('lead','practicante','desarrollador') and to_id es lead/practicante/desarrollador)` |
| `feedback_update_sender` | UPDATE | `using (from_id = auth.uid() and current_profile_role() in ('lead','practicante','desarrollador'))` · mismo `with check` |

Sin política de `DELETE`: el feedback no se borra desde la app.

**Privilegios de columna:** `SELECT`, `INSERT (to_id, situation, behavior, impact, private)`, `UPDATE (situation, behavior, impact, private)`. `from_id` tiene `default auth.uid()` y no se puede cambiar; `to_id` y `date` tampoco se pueden reasignar.

**Privacidad:** el campo `private` existe por el modelo pedido, pero en v1 **todo** el feedback es privado entre las dos personas. La política no lo consulta. Ni el lead ni el patrón tienen una política adicional. La migración `20261212000800` exige que emisor y receptor sean del equipo interno; la migración `20261214001100` añade `desarrollador` a esas listas.

### `requirements`, `risks`, `decisions`

Las tres tablas siguen el mismo patrón de la migración `20261214000900`, actualizado por `20261214001100`:

| Política | Operación | Expresión |
|---|---|---|
| `<tabla>_select_team` | SELECT | `current_profile_role() in ('lead','practicante','desarrollador','patron')` |
| `<tabla>_insert_team` | INSERT | `current_profile_role() in ('lead','practicante','desarrollador')` |
| `<tabla>_update_team` | UPDATE | `current_profile_role() in ('lead','practicante','desarrollador')` |
| `<tabla>_delete_lead` | DELETE | `current_profile_role() = 'lead'` |

**Privilegios de columna:** `SELECT` completo; `INSERT`/`UPDATE` solo con columnas editables (sin `id`, `code`, `created_at`, `updated_at`, `created_by` ni columnas generadas). Las secuencias `requirement_code_seq`, `risk_code_seq`, `decision_code_seq`, `report_code_seq` e `incident_code_seq` se conceden a `authenticated` para que el trigger asigne el código.

**Reglas de datos:**
- `risks.magnitude = probability * impact` (generada) y `risks.priority` por umbral: ≥70 `alta`, ≥40 `media`, resto `baja`. `mitigation` no puede quedar vacía.
- `requirements`, `risks` y `decisions` pueden enlazar una tarea con `task_id`; si la tarea se borra, la referencia queda en `NULL`.

**Retiro 0011:** se hace `drop` de `progress_reports` e `incidents`; las secuencias `report_code_seq` e `incident_code_seq` y sus triggers desaparecen con las tablas. El resto de tablas no conceden `created_by` en `INSERT`, por lo que el trigger/default lo fija a `auth.uid()`.

## Funciones `security definer`

| Función | Devuelve | Por qué |
|---|---|---|
| `current_profile_role()` | `text` | Evita recursión de RLS al leer `profiles` desde sus propias políticas. |
| `patron_tasks()` | `id, code, title, status, size, due_date, owner_name` | El patrón ve títulos sanitizados sin exponer `description`, `pr_url`, `blocked_reason`. |
| `patron_reviews()` | `id, task_code, task_title, status, requested_at, completed_at, reviewer_name` | Estado y SLA sin `notes` ni `checklist`. |
| `handle_new_user()` | trigger | Crea el perfil al alta en `auth.users`. |

Todas fijan `search_path = public, pg_temp`, revocan `EXECUTE` de `public` y conceden solo a `authenticated` (excepto el trigger).

## Cómo probar RLS

Ejecuta en el SQL Editor de Supabase. Reemplaza los UUID por los del seed.

```sql
-- Como lead (ve 5 tareas)
begin;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '11111111-1111-4111-8111-111111111111', 'role', 'authenticated')::text,
  true
);
set local role authenticated;
select count(*) as tareas_visibles from public.tasks; -- 5
rollback;
```

```sql
-- Como desarrollador: no puede cambiar su rol
begin;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;
update public.profiles set role = 'lead'
where id = '22222222-2222-4222-8222-222222222222'; -- ERROR: new row violates row-level security policy
rollback;
```

```sql
-- Como desarrollador: no puede leer feedback ajeno
-- (el seed solo tiene feedback entre lead y desarrollador, así que este usuario
--  sí es participante; crea un tercer usuario para probar el caso negativo).
```

```sql
-- Como patrón (tras cambiar temporalmente el rol de un usuario de prueba)
begin;
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '22222222-2222-4222-8222-222222222222', 'role', 'authenticated')::text,
  true
);
set local role authenticated;
select count(*) from public.tasks;        -- 0 (sin acceso directo)
select count(*) from public.patron_tasks(); -- 5 (solo columnas seguras)
rollback;
```

> `set local role authenticated` requiere que el rol exista (en Supabase existe). Si el SQL Editor se queja, ejecuta las pruebas desde `psql` con un JWT real o desde el frontend.

## Riesgos residuales

1. **Escritura directa y reglas de negocio:** mitigado en FASE 1. `authenticated` solo lee `tasks`; el backend escribe y valida WIP/transiciones. Queda el riesgo de que el backend tenga un bug, no de que el navegador lo salte.
2. **Secret key / `service_role`:** bypassa RLS por diseño. Cualquier fuga de esa clave equivale a acceso total. Rótala si se expone. La publishable key (`sb_publishable_...`) es pública y no sustituye a la secret key en el backend.
3. **Firma de tokens:** el backend valida por JWKS (ES256/RS256) en proyectos nuevos. Si el proyecto no tiene signing keys asimétricas, hay que activarlas o usar `Supabase__JwtMode=secret` como puente legacy. Ver `docs/decisiones-arquitectura.md` §4.
4. **Borrado de usuarios:** `reviews` usa `on delete restrict`; un usuario con revisiones no se puede borrar sin limpiar historial. Es intencional para no perder trazabilidad.
5. **Criterios:** `task_criteria` sigue con escritura directa. Un miembro puede marcar/desmarcar o editar criterios sin pasar por el backend; es intencional porque no cambian el flujo. El borrado sigue restringido a lead.
6. **Evidencia:** `tasks.evidence` es texto libre; no se valida que sea una URL. La regla de `done` acepta `pr_url` o `evidence`, no ambas.
