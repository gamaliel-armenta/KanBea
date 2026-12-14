-- ============================================================
-- FlowDesk · seed de desarrollo
-- Ejecutar después de las migraciones 0001, 0002 y 0003.
-- Usuarios: lead@flowdesk.local / practicante@flowdesk.local (cuenta de desarrollador)
-- Contraseña: FlowDesk123! (solo para el entorno local/pruebas)
-- El seed es idempotente: se puede volver a ejecutar.
-- ============================================================

begin;

-- 1. Usuarios de auth ------------------------------------------------
insert into auth.users (
	instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
	invited_at, confirmation_token, confirmation_sent_at, recovery_token, recovery_sent_at,
	email_change_token_new, email_change, email_change_sent_at, last_sign_in_at,
	raw_app_meta_data, raw_user_meta_data, is_super_admin, created_at, updated_at,
	phone, phone_confirmed_at, phone_change, phone_change_token, phone_change_sent_at,
	email_change_token_current, email_change_confirm_status, banned_until,
	reauthentication_token, reauthentication_sent_at, is_sso_user, deleted_at, is_anonymous
) values
(
	'00000000-0000-0000-0000-000000000000',
	'11111111-1111-4111-8111-111111111111',
	'authenticated', 'authenticated',
	'lead@flowdesk.local',
	extensions.crypt('FlowDesk123!', extensions.gen_salt('bf')),
	now(), null, 'seed-lead-confirmation', null, 'seed-lead-recovery', null, 'seed-lead-email-change-new', '', null, null,
	'{"provider":"email","providers":["email"]}'::jsonb,
	'{"display_name":"Gamaliel (lead)"}'::jsonb,
	null, now() - interval '10 days', now() - interval '10 days',
	null, null, '', '', null, 'seed-lead-email-change-current', 0, null, 'seed-lead-reauth', null, false, null, false
),
(
	'00000000-0000-0000-0000-000000000000',
	'22222222-2222-4222-8222-222222222222',
	'authenticated', 'authenticated',
	'practicante@flowdesk.local',
	extensions.crypt('FlowDesk123!', extensions.gen_salt('bf')),
	now(), null, 'seed-practicante-confirmation', null, 'seed-practicante-recovery', null, 'seed-practicante-email-change-new', '', null, null,
	'{"provider":"email","providers":["email"]}'::jsonb,
	'{"display_name":"Practicante"}'::jsonb,
	null, now() - interval '5 days', now() - interval '5 days',
	null, null, '', '', null, 'seed-practicante-email-change-current', 0, null, 'seed-practicante-reauth', null, false, null, false
)
on conflict (id) do nothing;

-- 2. Identidades de email -------------------------------------------
insert into auth.identities (
	id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at
) values
(
	gen_random_uuid(),
	'11111111-1111-4111-8111-111111111111',
	'{"sub":"11111111-1111-4111-8111-111111111111","email":"lead@flowdesk.local","email_verified":true,"phone_verified":false}'::jsonb,
	'email',
	'11111111-1111-4111-8111-111111111111',
	null, now() - interval '10 days', now() - interval '10 days'
),
(
	gen_random_uuid(),
	'22222222-2222-4222-8222-222222222222',
	'{"sub":"22222222-2222-4222-8222-222222222222","email":"practicante@flowdesk.local","email_verified":true,"phone_verified":false}'::jsonb,
	'email',
	'22222222-2222-4222-8222-222222222222',
	null, now() - interval '5 days', now() - interval '5 days'
)
on conflict do nothing;

-- 3. Perfiles (el trigger ya los creó; aquí se fijan los roles) ----
insert into public.profiles (id, display_name, role) values
	('11111111-1111-4111-8111-111111111111', 'Gamaliel (lead)', 'lead'),
	('22222222-2222-4222-8222-222222222222', 'Desarrollador', 'desarrollador')
on conflict (id) do update
	set display_name = excluded.display_name,
		role = excluded.role;

-- 4. Tareas de ejemplo ---------------------------------------------
-- Omitimos "code": el trigger 0006 lo genera con el prefijo de "kind".
insert into public.tasks (
	id, title, description, status, kind, owner_id, size, due_date,
	started_at, blocked_reason, blocked_since, pr_url, created_at, moved_at, done_at
) values
(
	'a0000000-0000-4000-8000-000000000001',
	'Definir contrato OpenAPI de autenticación',
	'Acordar request/response, códigos de error y ejemplos para /auth/login, /auth/refresh y /auth/logout. Debe quedar versionado en el repo.',
	'ready',
	'backend',
	'11111111-1111-4111-8111-111111111111',
	'S', current_date + 3,
	null, null, null, null,
	now() - interval '5 days', now() - interval '1 day', null
),
(
	'a0000000-0000-4000-8000-000000000002',
	'Implementar POST /auth/login con tests',
	'Validar email y contraseña, devolver 400/401 sin filtrar si el correo existe, y cubrir el caso con tests unitarios y de integración.',
	'in_progress',
	'backend',
	'22222222-2222-4222-8222-222222222222',
	'M', current_date + 2,
	now() - interval '1 day', null, null, null,
	now() - interval '4 days', now() - interval '20 hours', null
),
(
	'a0000000-0000-4000-8000-000000000003',
	'Formulario de login y manejo de errores',
	'Mostrar error de credenciales sin detalles internos, mantener el foco y permitir reintentar sin recargar.',
	'blocked',
	'frontend',
	'22222222-2222-4222-8222-222222222222',
	'M', current_date + 2,
	now() - interval '2 days',
	'Esperando el contrato OpenAPI (BK-001)',
	now() - interval '6 hours', null,
	now() - interval '4 days', now() - interval '6 hours', null
),
(
	'a0000000-0000-4000-8000-000000000004',
	'Documentar API de reservas en OpenAPI',
	'Agregar descripciones, ejemplos y esquema de errores a los endpoints de reservas; validar el schema en CI.',
	'in_review',
	'docs',
	'11111111-1111-4111-8111-111111111111',
	'M', current_date + 1,
	now() - interval '3 days', null, null,
	'https://github.com/ejemplo/flowdesk/pull/14',
	now() - interval '5 days', now() - interval '1 day', null
),
(
	'a0000000-0000-4000-8000-000000000005',
	'Corregir fechas del reporte con zona horaria',
	'El reporte mostraba un día menos por conversión UTC. Se agregó un test con cambio de horario y se verificó en America/Hermosillo.',
	'done',
	'bug',
	'22222222-2222-4222-8222-222222222222',
	'S', current_date - 2,
	now() - interval '4 days', null, null,
	'https://github.com/ejemplo/flowdesk/pull/12',
	now() - interval '5 days', now() - interval '2 days', now() - interval '2 days'
)
on conflict (id) do nothing;

-- 5. Criterios de aceptación ---------------------------------------
insert into public.task_criteria (id, task_id, text, checked, sort_order) values
	('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'Define /auth/login, /auth/refresh y /auth/logout', false, 0),
	('b0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000001', 'Incluye ejemplos de request/response y códigos de error', false, 1),
	('b0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000002', 'Valida email y contraseña con 400/401', false, 0),
	('b0000000-0000-4000-8000-000000000004', 'a0000000-0000-4000-8000-000000000002', 'Tiene tests unitarios y de integración', false, 1),
	('b0000000-0000-4000-8000-000000000005', 'a0000000-0000-4000-8000-000000000002', 'No registra contraseñas en logs', false, 2),
	('b0000000-0000-4000-8000-000000000006', 'a0000000-0000-4000-8000-000000000003', 'Muestra error de credenciales sin filtrar detalles', false, 0),
	('b0000000-0000-4000-8000-000000000007', 'a0000000-0000-4000-8000-000000000003', 'Mantiene el foco y permite reintentar', false, 1),
	('b0000000-0000-4000-8000-000000000008', 'a0000000-0000-4000-8000-000000000004', 'Todos los endpoints tienen descripción y ejemplo', true, 0),
	('b0000000-0000-4000-8000-000000000009', 'a0000000-0000-4000-8000-000000000004', 'El schema se valida en CI', false, 1),
	('b0000000-0000-4000-8000-000000000010', 'a0000000-0000-4000-8000-000000000005', 'Test que cubre cambio de horario', true, 0),
	('b0000000-0000-4000-8000-000000000011', 'a0000000-0000-4000-8000-000000000005', 'Reporte verificado en America/Hermosillo', true, 1)
on conflict (id) do nothing;

-- 6. Revisiones de ejemplo -----------------------------------------
insert into public.reviews (
	id, task_id, pr_url, requested_by, reviewer_id, status,
	review_type, artifact_name, complexity, result,
	requested_at, completed_at, checklist, notes
) values
(
	'c0000000-0000-4000-8000-000000000001',
	'a0000000-0000-4000-8000-000000000004',
	'https://github.com/ejemplo/flowdesk/pull/14',
	'11111111-1111-4111-8111-111111111111',
	'22222222-2222-4222-8222-222222222222',
	'pending',
	'crn', 'Documentar API de reservas en OpenAPI', 35, 'pending',
	now() - interval '4 hours', null,
	'{"nombres_claros":false,"tests":false,"manejo_errores":false,"sin_secretos":false,"sin_codigo_muerto":false,"documentacion":false}'::jsonb,
	null
),
(
	'c0000000-0000-4000-8000-000000000002',
	'a0000000-0000-4000-8000-000000000005',
	'https://github.com/ejemplo/flowdesk/pull/12',
	'22222222-2222-4222-8222-222222222222',
	'11111111-1111-4111-8111-111111111111',
	'approved',
	'crn', 'Corregir fechas del reporte con zona horaria', 20, 'accepted',
	now() - interval '3 days', now() - interval '2 days',
	'{"nombres_claros":true,"tests":true,"manejo_errores":true,"sin_secretos":true,"sin_codigo_muerto":true,"documentacion":true}'::jsonb,
	'Aprobado. El test cubre el cambio de horario y el reporte se verificó en Hermosillo.'
)
on conflict (id) do nothing;

-- 7. Documentos ----------------------------------------------------
insert into public.documents (id, type, title, body_md, status, owner_id, created_at, updated_at) values
(
	'd0000000-0000-4000-8000-000000000001',
	'charter',
	'Team charter de FlowDesk',
	$md$# Team charter · FlowDesk

## Propósito
Entregar software confiable sin sacrificar la salud del equipo.

## Acuerdos base
- WIP máximo: 1 tarea en curso por persona (2 en total).
- Ninguna tarea pasa a Hecho sin PR o evidencia enlazada.
- Las revisiones se responden en 24 h hábiles.
- El feedback va por SBI, en privado y sin audiencia.

## Comunicación
Asíncrona por defecto. Las decisiones difíciles se escriben antes de discutirse.
$md$,
	'active',
	'11111111-1111-4111-8111-111111111111',
	now() - interval '5 days', now() - interval '1 day'
),
(
	'd0000000-0000-4000-8000-000000000002',
	'adr',
	'ADR-0001: Monorepo, Supabase y backend C#',
	$md$# ADR-0001 · Monorepo y backend C#

## Contexto
Equipo de 2 personas, costo $0/mes y mantenimiento de una sola persona.

## Decisión
Monorepo con /frontend y /backend. Supabase para Postgres, Auth y Realtime. Backend C# para reglas, métricas y jobs.

## Alternativas
- Dos repos: más aislamiento, más fricción para cambios de contrato.
- Todo en Supabase: menos código, reglas de negocio débiles y sin jobs propios.

## Consecuencias
Un solo pipeline y un solo PR para cambios de contrato. El despliegue sigue separado: Cloudflare Workers y Render.
$md$,
	'active',
	'11111111-1111-4111-8111-111111111111',
	now() - interval '5 days', now() - interval '2 days'
),
(
	'd0000000-0000-4000-8000-000000000003',
	'runbook',
	'Runbook: despertar el backend en Render',
	$md$# Runbook · cold start de Render

1. Abrir https://flowdesk-api.onrender.com/health.
2. Si responde 503 o tarda, esperar hasta 60 s (el servicio gratuito se suspendió).
3. Reintentar una vez.
4. Si sigue caído, revisar los logs en Render y avisar en el canal del equipo.

No reiniciar el servicio sin avisar: el cold start afecta a ambos.
$md$,
	'active',
	'22222222-2222-4222-8222-222222222222',
	now() - interval '4 days', now() - interval '1 day'
)
on conflict (id) do nothing;

-- 8. Acuerdos ------------------------------------------------------
insert into public.agreements (id, text, category, pinned, created_by, created_at) values
(
	'e0000000-0000-4000-8000-000000000001',
	'WIP máximo: 1 tarea en curso por persona (2 en total).',
	'wip', true,
	'11111111-1111-4111-8111-111111111111', now() - interval '5 days'
),
(
	'e0000000-0000-4000-8000-000000000002',
	'Ninguna tarea pasa a Hecho sin PR o evidencia enlazada.',
	'dod', true,
	'11111111-1111-4111-8111-111111111111', now() - interval '5 days'
),
(
	'e0000000-0000-4000-8000-000000000003',
	'Las revisiones se responden en un máximo de 24 h hábiles.',
	'review_sla', true,
	'22222222-2222-4222-8222-222222222222', now() - interval '4 days'
),
(
	'e0000000-0000-4000-8000-000000000004',
	'Los viernes no se publican cambios después de las 16:00.',
	'publicacion', false,
	'11111111-1111-4111-8111-111111111111', now() - interval '3 days'
)
on conflict (id) do nothing;

-- 9. Feedback SBI privado ------------------------------------------
insert into public.feedback (
	id, from_id, to_id, situation, behavior, impact, date, private
) values
(
	'f0000000-0000-4000-8000-000000000001',
	'11111111-1111-4111-8111-111111111111',
	'22222222-2222-4222-8222-222222222222',
	'Durante la demo del viernes',
	'Presentaste el endpoint sin el enlace al PR ni los tests.',
	'El patrón no pudo verificar el avance y tuvimos que repetir la demo.',
	current_date - 3, true
),
(
	'f0000000-0000-4000-8000-000000000002',
	'22222222-2222-4222-8222-222222222222',
	'11111111-1111-4111-8111-111111111111',
	'En el planning del lunes',
	'Reasignaste mi tarea sin preguntar y sin dejar el motivo escrito.',
	'Perdí el contexto y tuve que rehacer el análisis.',
	current_date - 2, true
)
on conflict (id) do nothing;

commit;
