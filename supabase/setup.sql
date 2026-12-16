-- FlowDesk · instalación completa de base de datos (Supabase)
-- Generado automáticamente desde supabase/migrations/*.sql por scripts/build-supabase-setup.mjs.
-- Ejecutar en el SQL Editor de un proyecto NUEVO o con respaldo reciente.
-- Para usuarios demo, ejecutar después supabase/seed.sql (solo en desarrollo).
-- No editar a mano: modificar la migración correspondiente y regenerar.

-- ============================================================
-- 20261212000100_schema.sql
-- ============================================================

-- ============================================================
-- FlowDesk · FASE 0 · 0001 Esquema base
-- Ejecutar en el SQL Editor de Supabase en este orden:
--   0001_schema.sql -> 0002_functions.sql -> 0003_rls.sql -> seed.sql
-- ============================================================

create extension if not exists pgcrypto with schema extensions;

-- Códigos legibles T-001, T-002...
create sequence if not exists public.task_code_seq as bigint start with 1 increment by 1;

-- ------------------------------------------------------------
-- profiles: espejo de auth.users con el rol del equipo.
-- El rol del JWT de Supabase es "authenticated" para todos;
-- el rol del equipo vive aquí y se consulta con current_profile_role().
-- ------------------------------------------------------------
create table if not exists public.profiles (
	id uuid primary key references auth.users (id) on delete cascade,
	display_name text not null,
	role text not null default 'practicante',
	created_at timestamptz not null default now(),
	constraint profiles_display_name_chk check (char_length(btrim(display_name)) between 1 and 80),
	constraint profiles_role_chk check (role in ('lead', 'practicante', 'patron'))
);

-- ------------------------------------------------------------
-- tasks
-- ------------------------------------------------------------
create table if not exists public.tasks (
	id uuid primary key default gen_random_uuid(),
	code text not null unique default ('T-' || lpad(nextval('public.task_code_seq')::text, 3, '0')),
	title text not null,
	description text not null default '',
	status text not null default 'backlog',
	owner_id uuid references public.profiles (id) on delete set null,
	size text not null default 'M',
	due_date date,
	started_at timestamptz,
	blocked_reason text,
	blocked_since timestamptz,
	pr_url text,
	created_at timestamptz not null default now(),
	moved_at timestamptz not null default now(),
	done_at timestamptz,
	archived_at timestamptz,
	constraint tasks_title_chk check (char_length(btrim(title)) between 3 and 200),
	constraint tasks_status_chk check (status in ('backlog', 'ready', 'in_progress', 'blocked', 'in_review', 'done')),
	constraint tasks_size_chk check (size in ('S', 'M', 'L')),
	constraint tasks_blocked_reason_chk check (
		status <> 'blocked'
		or (blocked_reason is not null and char_length(btrim(blocked_reason)) > 0)
	),
	constraint tasks_done_evidence_chk check (
		status <> 'done'
		or (pr_url is not null and char_length(btrim(pr_url)) > 0)
	)
);

-- ------------------------------------------------------------
-- task_criteria: checklist de aceptación.
-- ------------------------------------------------------------
create table if not exists public.task_criteria (
	id uuid primary key default gen_random_uuid(),
	task_id uuid not null references public.tasks (id) on delete cascade,
	text text not null,
	checked boolean not null default false,
	sort_order integer not null default 0,
	created_at timestamptz not null default now(),
	constraint task_criteria_text_chk check (char_length(btrim(text)) > 0)
);

-- ------------------------------------------------------------
-- reviews: tracking de revisiones por par. No reemplaza GitHub.
-- ------------------------------------------------------------
create table if not exists public.reviews (
	id uuid primary key default gen_random_uuid(),
	task_id uuid not null references public.tasks (id) on delete cascade,
	pr_url text not null,
	requested_by uuid not null default auth.uid() references public.profiles (id) on delete restrict,
	reviewer_id uuid not null references public.profiles (id) on delete restrict,
	status text not null default 'pending',
	requested_at timestamptz not null default now(),
	completed_at timestamptz,
	checklist jsonb not null default '{}'::jsonb,
	notes text,
	constraint reviews_pr_url_chk check (char_length(btrim(pr_url)) > 0),
	constraint reviews_status_chk check (status in ('pending', 'in_progress', 'changes_requested', 'approved')),
	constraint reviews_distinct_people_chk check (reviewer_id <> requested_by),
	constraint reviews_completed_chk check (
		status not in ('changes_requested', 'approved')
		or completed_at is not null
	)
);

-- ------------------------------------------------------------
-- documents: ADR, runbook, charter, decision, risk, other.
-- search_vector se añade ya para la búsqueda de FASE 3.
-- ------------------------------------------------------------
create table if not exists public.documents (
	id uuid primary key default gen_random_uuid(),
	type text not null,
	title text not null,
	body_md text not null default '',
	status text not null default 'draft',
	owner_id uuid default auth.uid() references public.profiles (id) on delete set null,
	created_at timestamptz not null default now(),
	updated_at timestamptz not null default now(),
	search_vector tsvector generated always as (
		to_tsvector('spanish'::regconfig, coalesce(title, '') || ' ' || coalesce(body_md, ''))
	) stored,
	constraint documents_title_chk check (char_length(btrim(title)) between 3 and 200),
	constraint documents_type_chk check (type in ('adr', 'runbook', 'charter', 'decision', 'risk', 'other')),
	constraint documents_status_chk check (status in ('draft', 'active', 'archived'))
);

-- ------------------------------------------------------------
-- agreements: acuerdos del equipo, visibles para el patrón.
-- ------------------------------------------------------------
create table if not exists public.agreements (
	id uuid primary key default gen_random_uuid(),
	text text not null,
	category text not null default 'otro',
	pinned boolean not null default true,
	created_by uuid default auth.uid() references public.profiles (id) on delete set null,
	created_at timestamptz not null default now(),
	constraint agreements_text_chk check (char_length(btrim(text)) > 0),
	constraint agreements_category_chk check (category in ('wip', 'dod', 'review_sla', 'publicacion', 'otro'))
);

-- ------------------------------------------------------------
-- feedback: SBI privado entre emisor y receptor.
-- private queda reservado; en v1 RLS ignora el valor y todo es privado.
-- ------------------------------------------------------------
create table if not exists public.feedback (
	id uuid primary key default gen_random_uuid(),
	from_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
	to_id uuid not null references public.profiles (id) on delete cascade,
	situation text not null,
	behavior text not null,
	impact text not null,
	date date not null default current_date,
	private boolean not null default true,
	created_at timestamptz not null default now(),
	constraint feedback_distinct_people_chk check (from_id <> to_id),
	constraint feedback_situation_chk check (char_length(btrim(situation)) > 0),
	constraint feedback_behavior_chk check (char_length(btrim(behavior)) > 0),
	constraint feedback_impact_chk check (char_length(btrim(impact)) > 0)
);

-- ------------------------------------------------------------
-- Índices
-- ------------------------------------------------------------
create index if not exists tasks_status_idx on public.tasks (status);
create index if not exists tasks_owner_id_idx on public.tasks (owner_id);
create index if not exists tasks_active_idx on public.tasks (status) where archived_at is null;
create index if not exists tasks_due_date_idx
	on public.tasks (due_date)
	where archived_at is null and status <> 'done';

create index if not exists task_criteria_task_id_idx on public.task_criteria (task_id);

create index if not exists reviews_status_idx on public.reviews (status);
create index if not exists reviews_reviewer_id_idx on public.reviews (reviewer_id);
create index if not exists reviews_task_id_idx on public.reviews (task_id);

create index if not exists documents_type_idx on public.documents (type);
create index if not exists documents_status_idx on public.documents (status);
create index if not exists documents_search_idx on public.documents using gin (search_vector);

create index if not exists agreements_pinned_idx on public.agreements (pinned, created_at desc);

create index if not exists feedback_from_id_idx on public.feedback (from_id);
create index if not exists feedback_to_id_idx on public.feedback (to_id);
create index if not exists feedback_date_idx on public.feedback (date desc);

-- ------------------------------------------------------------
-- Triggers de mantenimiento
-- ------------------------------------------------------------
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
	new.updated_at := now();
	return new;
end;
$$;

drop trigger if exists documents_touch_updated_at on public.documents;
create trigger documents_touch_updated_at
	before update on public.documents
	for each row
	execute function public.touch_updated_at();

-- Rellena timestamps al crear una tarea (el cliente no los fija).
create or replace function public.tasks_before_insert()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
	new.moved_at := coalesce(new.moved_at, now());

	if new.status = 'in_progress' and new.started_at is null then
		new.started_at := now();
	end if;

	if new.status = 'blocked' then
		new.blocked_since := coalesce(new.blocked_since, now());
	end if;

	if new.status = 'done' then
		new.done_at := coalesce(new.done_at, now());
	end if;

	return new;
end;
$$;

-- Mantiene timestamps y limpia el bloqueo al salir de 'blocked'.
create or replace function public.tasks_before_update()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
	if new.status is distinct from old.status then
		new.moved_at := now();

		if new.status = 'in_progress' and new.started_at is null then
			new.started_at := now();
		end if;

		if new.status = 'blocked' then
			new.blocked_since := coalesce(new.blocked_since, now());
		else
			new.blocked_since := null;
			new.blocked_reason := null;
		end if;

		if new.status = 'done' then
			new.done_at := coalesce(new.done_at, now());
		else
			new.done_at := null;
		end if;
	end if;

	return new;
end;
$$;

drop trigger if exists tasks_before_insert on public.tasks;
create trigger tasks_before_insert
	before insert on public.tasks
	for each row
	execute function public.tasks_before_insert();

drop trigger if exists tasks_before_update on public.tasks;
create trigger tasks_before_update
	before update on public.tasks
	for each row
	execute function public.tasks_before_update();

-- completed_at coherente con el estado de la revisión.
create or replace function public.reviews_before_write()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
	if new.status in ('changes_requested', 'approved') then
		new.completed_at := coalesce(new.completed_at, now());
	else
		new.completed_at := null;
	end if;

	return new;
end;
$$;

drop trigger if exists reviews_before_write on public.reviews;
create trigger reviews_before_write
	before insert or update on public.reviews
	for each row
	execute function public.reviews_before_write();

-- ============================================================
-- 20261212000200_functions.sql
-- ============================================================

-- ============================================================
-- FlowDesk · FASE 0 · 0002 Funciones
-- ============================================================

-- ------------------------------------------------------------
-- Rol del equipo del usuario autenticado.
-- SECURITY DEFINER: lee profiles sin disparar de nuevo RLS
-- (si lo hiciera, las políticas de profiles entrarían en recursión).
-- ------------------------------------------------------------
create or replace function public.current_profile_role()
returns text
language sql
stable
security definer
set search_path = public, pg_temp
as $$
	select p.role
	from public.profiles p
	where p.id = auth.uid()
	limit 1;
$$;

revoke all on function public.current_profile_role() from public;
grant execute on function public.current_profile_role() to authenticated;

-- ------------------------------------------------------------
-- Crea el perfil al dar de alta un usuario en auth.users.
-- El rol por defecto es 'practicante'; el primer lead se promueve
-- con un update administrativo (ver README).
-- ------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
	v_display_name text;
begin
	v_display_name := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'display_name', '')), '');

	if v_display_name is null or char_length(v_display_name) = 0 then
		v_display_name := split_part(coalesce(new.email, ''), '@', 1);
	end if;

	if v_display_name is null or char_length(v_display_name) = 0 then
		v_display_name := 'usuario';
	end if;

	v_display_name := left(v_display_name, 80);

	insert into public.profiles (id, display_name, role)
	values (new.id, v_display_name, 'practicante')
	on conflict (id) do nothing;

	return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
	after insert on auth.users
	for each row
	execute function public.handle_new_user();

-- ------------------------------------------------------------
-- Vista sanitizada para el patrón: solo columnas seguras.
-- RLS no puede ocultar columnas, así que se cierra el acceso
-- directo a tasks y se expone esta función.
-- ------------------------------------------------------------
create or replace function public.patron_tasks()
returns table (
	id uuid,
	code text,
	title text,
	status text,
	size text,
	due_date date,
	owner_name text
)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
	select
		t.id,
		t.code,
		t.title,
		t.status,
		t.size,
		t.due_date,
		p.display_name
	from public.tasks t
	left join public.profiles p on p.id = t.owner_id
	where public.current_profile_role() = 'patron'
		and t.archived_at is null
	order by t.due_date nulls last, t.moved_at desc;
$$;

revoke all on function public.patron_tasks() from public;
grant execute on function public.patron_tasks() to authenticated;

-- ------------------------------------------------------------
-- Revisiones para el patrón: estado y SLA, sin notes ni checklist.
-- ------------------------------------------------------------
create or replace function public.patron_reviews()
returns table (
	id uuid,
	task_code text,
	task_title text,
	status text,
	requested_at timestamptz,
	completed_at timestamptz,
	reviewer_name text
)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
	select
		r.id,
		t.code,
		t.title,
		r.status,
		r.requested_at,
		r.completed_at,
		p.display_name
	from public.reviews r
	join public.tasks t on t.id = r.task_id
	left join public.profiles p on p.id = r.reviewer_id
	where public.current_profile_role() = 'patron'
	order by r.requested_at asc;
$$;

revoke all on function public.patron_reviews() from public;
grant execute on function public.patron_reviews() to authenticated;

-- ============================================================
-- 20261212000300_rls.sql
-- ============================================================

-- ============================================================
-- FlowDesk · FASE 0 · 0003 RLS y privilegios
-- Regla base: el acceso directo a tablas queda para lead y
-- practicante. El patrón solo lee lo permitido y, en tasks y
-- reviews, pasa por funciones security definer con columnas seguras.
-- ============================================================

alter table public.profiles enable row level security;
alter table public.tasks enable row level security;
alter table public.task_criteria enable row level security;
alter table public.reviews enable row level security;
alter table public.documents enable row level security;
alter table public.agreements enable row level security;
alter table public.feedback enable row level security;

-- ------------------------------------------------------------
-- profiles
-- ------------------------------------------------------------
drop policy if exists profiles_select_team on public.profiles;
create policy profiles_select_team on public.profiles
	for select to authenticated
	using (public.current_profile_role() in ('lead', 'practicante', 'patron'));

drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self on public.profiles
	for update to authenticated
	using (id = auth.uid())
	with check (id = auth.uid() and role = public.current_profile_role());

drop policy if exists profiles_update_lead on public.profiles;
create policy profiles_update_lead on public.profiles
	for update to authenticated
	using (public.current_profile_role() = 'lead')
	with check (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- tasks
-- ------------------------------------------------------------
drop policy if exists tasks_select_team on public.tasks;
create policy tasks_select_team on public.tasks
	for select to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists tasks_insert_team on public.tasks;
create policy tasks_insert_team on public.tasks
	for insert to authenticated
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists tasks_update_team on public.tasks;
create policy tasks_update_team on public.tasks
	for update to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'))
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists tasks_delete_lead on public.tasks;
create policy tasks_delete_lead on public.tasks
	for delete to authenticated
	using (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- task_criteria
-- ------------------------------------------------------------
drop policy if exists task_criteria_select_team on public.task_criteria;
create policy task_criteria_select_team on public.task_criteria
	for select to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists task_criteria_insert_team on public.task_criteria;
create policy task_criteria_insert_team on public.task_criteria
	for insert to authenticated
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists task_criteria_update_team on public.task_criteria;
create policy task_criteria_update_team on public.task_criteria
	for update to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'))
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists task_criteria_delete_lead on public.task_criteria;
create policy task_criteria_delete_lead on public.task_criteria
	for delete to authenticated
	using (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- reviews
-- ------------------------------------------------------------
drop policy if exists reviews_select_team on public.reviews;
create policy reviews_select_team on public.reviews
	for select to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists reviews_insert_team on public.reviews;
create policy reviews_insert_team on public.reviews
	for insert to authenticated
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists reviews_update_team on public.reviews;
create policy reviews_update_team on public.reviews
	for update to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'))
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists reviews_delete_lead on public.reviews;
create policy reviews_delete_lead on public.reviews
	for delete to authenticated
	using (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- documents
-- ------------------------------------------------------------
drop policy if exists documents_select_team_or_patron on public.documents;
create policy documents_select_team_or_patron on public.documents
	for select to authenticated
	using (
		public.current_profile_role() in ('lead', 'practicante')
		or (
			public.current_profile_role() = 'patron'
			and type in ('charter', 'decision', 'risk')
		)
	);

drop policy if exists documents_insert_team on public.documents;
create policy documents_insert_team on public.documents
	for insert to authenticated
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists documents_update_team on public.documents;
create policy documents_update_team on public.documents
	for update to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'))
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists documents_delete_lead on public.documents;
create policy documents_delete_lead on public.documents
	for delete to authenticated
	using (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- agreements
-- ------------------------------------------------------------
drop policy if exists agreements_select_team on public.agreements;
create policy agreements_select_team on public.agreements
	for select to authenticated
	using (public.current_profile_role() in ('lead', 'practicante', 'patron'));

drop policy if exists agreements_insert_team on public.agreements;
create policy agreements_insert_team on public.agreements
	for insert to authenticated
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists agreements_update_team on public.agreements;
create policy agreements_update_team on public.agreements
	for update to authenticated
	using (public.current_profile_role() in ('lead', 'practicante'))
	with check (public.current_profile_role() in ('lead', 'practicante'));

drop policy if exists agreements_delete_lead on public.agreements;
create policy agreements_delete_lead on public.agreements
	for delete to authenticated
	using (public.current_profile_role() = 'lead');

-- ------------------------------------------------------------
-- feedback: solo emisor y receptor. Sin lectura para el patrón.
-- Sin delete en v1: el historial no se borra.
-- ------------------------------------------------------------
drop policy if exists feedback_select_participants on public.feedback;
create policy feedback_select_participants on public.feedback
	for select to authenticated
	using (from_id = auth.uid() or to_id = auth.uid());

drop policy if exists feedback_insert_sender on public.feedback;
create policy feedback_insert_sender on public.feedback
	for insert to authenticated
	with check (from_id = auth.uid());

drop policy if exists feedback_update_sender on public.feedback;
create policy feedback_update_sender on public.feedback
	for update to authenticated
	using (from_id = auth.uid())
	with check (from_id = auth.uid());

-- ------------------------------------------------------------
-- Privilegios de tabla y columna
-- ------------------------------------------------------------
revoke all on table public.profiles from anon, authenticated;
grant select on table public.profiles to authenticated;
-- "role" incluido a nivel de columna; RLS impide que un no-lead lo cambie.
grant update (display_name, role) on table public.profiles to authenticated;

revoke all on table public.tasks from anon, authenticated;
grant select on table public.tasks to authenticated;
grant insert (title, description, status, owner_id, size, due_date, pr_url, blocked_reason)
	on table public.tasks to authenticated;
grant update (title, description, status, owner_id, size, due_date, pr_url, blocked_reason, archived_at)
	on table public.tasks to authenticated;
grant delete on table public.tasks to authenticated;

revoke all on table public.task_criteria from anon, authenticated;
grant select on table public.task_criteria to authenticated;
grant insert (task_id, text, checked, sort_order) on table public.task_criteria to authenticated;
grant update (text, checked, sort_order) on table public.task_criteria to authenticated;
grant delete on table public.task_criteria to authenticated;

revoke all on table public.reviews from anon, authenticated;
grant select on table public.reviews to authenticated;
grant insert (task_id, pr_url, reviewer_id, status, checklist, notes) on table public.reviews to authenticated;
grant update (pr_url, status, checklist, notes) on table public.reviews to authenticated;
grant delete on table public.reviews to authenticated;

revoke all on table public.documents from anon, authenticated;
grant select on table public.documents to authenticated;
grant insert (type, title, body_md, status) on table public.documents to authenticated;
grant update (type, title, body_md, status, owner_id) on table public.documents to authenticated;
grant delete on table public.documents to authenticated;

revoke all on table public.agreements from anon, authenticated;
grant select on table public.agreements to authenticated;
grant insert (text, category, pinned) on table public.agreements to authenticated;
grant update (text, category, pinned) on table public.agreements to authenticated;
grant delete on table public.agreements to authenticated;

revoke all on table public.feedback from anon, authenticated;
grant select on table public.feedback to authenticated;
grant insert (to_id, situation, behavior, impact, private) on table public.feedback to authenticated;
grant update (situation, behavior, impact, private) on table public.feedback to authenticated;

revoke all on sequence public.task_code_seq from anon, authenticated;
grant usage, select on sequence public.task_code_seq to authenticated;

grant usage on schema public to authenticated;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant execute on function public.current_profile_role() to service_role;
grant execute on function public.patron_tasks() to service_role;
grant execute on function public.patron_reviews() to service_role;

-- ------------------------------------------------------------
-- Realtime para tasks y reviews (si la publicación existe)
-- ------------------------------------------------------------
do $$
begin
	if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
		and not exists (
			select 1
			from pg_publication_tables
			where pubname = 'supabase_realtime'
				and schemaname = 'public'
				and tablename = 'tasks'
		)
	then
		execute 'alter publication supabase_realtime add table public.tasks';
	end if;
end;
$$;

do $$
begin
	if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
		and not exists (
			select 1
			from pg_publication_tables
			where pubname = 'supabase_realtime'
				and schemaname = 'public'
				and tablename = 'reviews'
		)
	then
		execute 'alter publication supabase_realtime add table public.reviews';
	end if;
end;
$$;

-- ============================================================
-- 20261212000400_tasks_evidence.sql
-- ============================================================

-- FlowDesk · FASE 1
-- Evidencia de cierre además del enlace al PR.
-- Regla: una tarea en 'done' debe tener pr_url o evidence.

alter table public.tasks
	add column if not exists evidence text;

alter table public.tasks drop constraint if exists tasks_done_evidence_chk;

alter table public.tasks
	add constraint tasks_done_evidence_chk check (
		status <> 'done'
		or coalesce(btrim(pr_url), '') <> ''
		or coalesce(btrim(evidence), '') <> ''
	);

alter table public.tasks drop constraint if exists tasks_evidence_length_chk;
alter table public.tasks
	add constraint tasks_evidence_length_chk check (
		evidence is null or char_length(evidence) <= 2000
	);

alter table public.tasks drop constraint if exists tasks_pr_url_length_chk;
alter table public.tasks
	add constraint tasks_pr_url_length_chk check (
		pr_url is null or char_length(pr_url) <= 500
	);

-- Los grants de 0003 son por columna; la columna nueva necesita los suyos.
grant insert (evidence) on table public.tasks to authenticated;
grant update (evidence) on table public.tasks to authenticated;

-- ============================================================
-- 20261212000500_tasks_backend_only.sql
-- ============================================================

-- FASE 1 · Las escrituras de tasks pasan exclusivamente por el backend C#.
--
-- Motivo: la validación de transiciones, WIP y evidencia vive en TaskService.
-- Si `authenticated` conserva INSERT/UPDATE/DELETE directo sobre tasks, cualquier
-- miembro del equipo puede saltarse esas reglas llamando a PostgREST. El backend
-- usa service_role para escribir (bypass RLS) y aplica la autorización por rol.
--
-- Se conserva el SELECT para el tablero (RLS decide qué filas ve cada rol) y se
-- mantiene la lectura del patrón vía patron_tasks(). task_criteria sigue con
-- escritura directa porque no tiene reglas de flujo.

revoke insert, update, delete on table public.tasks from authenticated;
-- 0004 concedió INSERT/UPDATE a nivel de columna para evidence; un REVOKE de tabla
-- no elimina esos privilegios de columna. Se revocan explícitamente.
revoke insert (evidence), update (evidence) on table public.tasks from authenticated;
revoke usage, select on sequence public.task_code_seq from authenticated;

grant select on table public.tasks to authenticated;
grant usage, select on sequence public.task_code_seq to service_role;
grant select, insert, update, delete on table public.tasks to service_role;

-- ============================================================
-- 20261212000600_kinds_reviews_docs.sql
-- ============================================================

-- ============================================================
-- FlowDesk · FASE 1.5 · tipos de tarjeta, revisiones y documentos
-- IDs legibles: FT, BK, BUG, DOC, OPS, QA, UX, SEC, DATA
-- Revisiones: RXP-XXX. Documentos: DOC-XXX.
-- ============================================================

begin;

-- ------------------------------------------------------------
-- 1. Tipo de tarjeta y generación de código por prefijo
-- ------------------------------------------------------------
alter table public.tasks add column if not exists kind text not null default 'frontend';

alter table public.tasks drop constraint if exists tasks_kind_chk;
alter table public.tasks
	add constraint tasks_kind_chk
	check (kind in ('frontend', 'backend', 'bug', 'docs', 'ops', 'qa', 'ux', 'security', 'data'));

-- El código ya no se genera con la secuencia T-; lo hace el trigger según kind.
alter table public.tasks alter column code drop default;

create sequence if not exists public.task_code_ft_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_bk_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_bug_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_doc_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_ops_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_qa_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_ux_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_sec_seq as bigint start 1 increment by 1;
create sequence if not exists public.task_code_data_seq as bigint start 1 increment by 1;

create or replace function public.next_task_code(p_kind text)
returns text
language plpgsql
as $$
declare
	prefix text;
	seq_name text;
	n bigint;
begin
	prefix := case p_kind
		when 'backend' then 'BK'
		when 'bug' then 'BUG'
		when 'docs' then 'DOC'
		when 'ops' then 'OPS'
		when 'qa' then 'QA'
		when 'ux' then 'UX'
		when 'security' then 'SEC'
		when 'data' then 'DATA'
		else 'FT'
	end;

	seq_name := 'public.task_code_' || lower(prefix) || '_seq';
	execute format('select nextval(%L)', seq_name) into n;
	return prefix || '-' || lpad(n::text, 3, '0');
end;
$$;

create or replace function public.tasks_set_code()
returns trigger
language plpgsql
as $$
begin
	if new.code is null or length(btrim(new.code)) = 0 then
		new.code := public.next_task_code(new.kind);
	end if;
	return new;
end;
$$;

drop trigger if exists tasks_set_code on public.tasks;
create trigger tasks_set_code
	before insert on public.tasks
	for each row execute function public.tasks_set_code();

-- Re-codificar las tarjetas anteriores (T-001...) con el prefijo de su tipo.
do $$
declare
	r record;
begin
	for r in select id, kind from public.tasks where code ~ '^T-[0-9]+$' loop
		update public.tasks set code = public.next_task_code(r.kind) where id = r.id;
	end loop;
end $$;

-- ------------------------------------------------------------
-- 2. Revisiones por par: RXP y checklist de análisis
-- ------------------------------------------------------------
alter table public.reviews alter column task_id drop not null;
alter table public.reviews alter column pr_url drop not null;
alter table public.reviews drop constraint if exists reviews_pr_url_chk;

alter table public.reviews add column if not exists artifact_name text;
alter table public.reviews add column if not exists review_type text;
alter table public.reviews add column if not exists complexity smallint;
alter table public.reviews add column if not exists result text not null default 'pending';

create sequence if not exists public.review_code_seq as bigint start 1 increment by 1;

alter table public.reviews add column if not exists code text;
update public.reviews
set code = 'RXP-' || lpad(nextval('public.review_code_seq')::text, 3, '0')
where code is null;
alter table public.reviews alter column code set not null;
create unique index if not exists reviews_code_key on public.reviews (code);

alter table public.reviews drop constraint if exists reviews_review_type_chk;
alter table public.reviews
	add constraint reviews_review_type_chk
	check (
		review_type is null
		or review_type in ('crn', 'hu', 'ecu', 'mcu', 'casos_prueba', 'prototipo', 'eiu', 'codigo')
	);

alter table public.reviews drop constraint if exists reviews_result_chk;
alter table public.reviews
	add constraint reviews_result_chk
	check (result in ('pending', 'accepted', 'rejected'));

alter table public.reviews drop constraint if exists reviews_complexity_chk;
alter table public.reviews
	add constraint reviews_complexity_chk
	check (complexity is null or complexity between 0 and 100);

create or replace function public.reviews_set_code()
returns trigger
language plpgsql
as $$
begin
	if new.code is null or length(btrim(new.code)) = 0 then
		new.code := 'RXP-' || lpad(nextval('public.review_code_seq')::text, 3, '0');
	end if;
	return new;
end;
$$;

drop trigger if exists reviews_set_code on public.reviews;
create trigger reviews_set_code
	before insert on public.reviews
	for each row execute function public.reviews_set_code();

-- ------------------------------------------------------------
-- 3. Documentos: DOC-XXX
-- ------------------------------------------------------------
create sequence if not exists public.document_code_seq as bigint start 1 increment by 1;

alter table public.documents add column if not exists code text;
update public.documents
set code = 'DOC-' || lpad(nextval('public.document_code_seq')::text, 3, '0')
where code is null;
alter table public.documents alter column code set not null;
create unique index if not exists documents_code_key on public.documents (code);

create or replace function public.documents_set_code()
returns trigger
language plpgsql
as $$
begin
	if new.code is null or length(btrim(new.code)) = 0 then
		new.code := 'DOC-' || lpad(nextval('public.document_code_seq')::text, 3, '0');
	end if;
	return new;
end;
$$;

drop trigger if exists documents_set_code on public.documents;
create trigger documents_set_code
	before insert on public.documents
	for each row execute function public.documents_set_code();

-- ------------------------------------------------------------
-- 4. Privilegios para escritura directa de revisiones/documentos
-- ------------------------------------------------------------
grant usage, select on sequence public.review_code_seq to authenticated;
grant usage, select on sequence public.document_code_seq to authenticated;

revoke insert, update on public.reviews from authenticated;
grant insert (task_id, pr_url, reviewer_id, status, checklist, notes, review_type, artifact_name, complexity, result)
	on public.reviews to authenticated;
grant update (pr_url, status, checklist, notes, review_type, artifact_name, complexity, result)
	on public.reviews to authenticated;

revoke insert, update on public.documents from authenticated;
grant insert (type, title, body_md, status, owner_id) on public.documents to authenticated;
grant update (type, title, body_md, status, owner_id) on public.documents to authenticated;

commit;

-- ============================================================
-- 20261212000700_agreements_archive.sql
-- ============================================================

-- ============================================================
-- FlowDesk · FASE 5 · archivar acuerdos sin borrarlos
-- ============================================================
begin;

alter table public.agreements
	add column if not exists archived_at timestamptz;

create index if not exists agreements_active_idx
	on public.agreements (archived_at)
	where archived_at is null;

grant update (text, category, pinned, archived_at)
	on public.agreements to authenticated;

commit;

-- ============================================================
-- 20261212000800_feedback_team_only.sql
-- ============================================================

-- ============================================================
-- FlowDesk · FASE 5 · feedback privado, solo equipo interno
-- El patrón no puede leer feedback, ni aunque sea receptor.
-- ============================================================
begin;

drop policy if exists feedback_select_participants on public.feedback;
create policy feedback_select_participants on public.feedback
	for select to authenticated
	using (
		(from_id = auth.uid() or to_id = auth.uid())
		and public.current_profile_role() in ('lead', 'practicante')
	);

drop policy if exists feedback_insert_sender on public.feedback;
create policy feedback_insert_sender on public.feedback
	for insert to authenticated
	with check (
		from_id = auth.uid()
		and public.current_profile_role() in ('lead', 'practicante')
		and exists (
			select 1
			from public.profiles p
			where p.id = to_id
			  and p.role in ('lead', 'practicante')
		)
	);

drop policy if exists feedback_update_sender on public.feedback;
create policy feedback_update_sender on public.feedback
	for update to authenticated
	using (
		from_id = auth.uid()
		and public.current_profile_role() in ('lead', 'practicante')
	)
	with check (
		from_id = auth.uid()
		and public.current_profile_role() in ('lead', 'practicante')
	);

commit;

-- ============================================================
-- 20261214000900_project_modules.sql
-- ============================================================

-- ============================================================
-- FlowDesk · Módulos de proyecto
-- Requisitos (HU), riesgos (RSK), decisiones (DEC),
-- reportes de avance (REP) e incidencias (INC).
-- Basado en las plantillas de gestión de SIDIENE / ISO/IEC 29110.
-- ============================================================
begin;

-- ------------------------------------------------------------
-- Secuencias de códigos legibles
-- ------------------------------------------------------------
create sequence if not exists public.requirement_code_seq as bigint start 1 increment by 1;
create sequence if not exists public.risk_code_seq as bigint start 1 increment by 1;
create sequence if not exists public.decision_code_seq as bigint start 1 increment by 1;
create sequence if not exists public.report_code_seq as bigint start 1 increment by 1;
create sequence if not exists public.incident_code_seq as bigint start 1 increment by 1;

create or replace function public.assign_project_module_code()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
	prefix text := tg_argv[0];
	seq_name text := tg_argv[1];
begin
	if new.code is null or length(btrim(new.code)) = 0 then
		new.code := prefix || '-' || lpad(nextval(seq_name::regclass)::text, 3, '0');
	end if;
	return new;
end;
$$;

-- ------------------------------------------------------------
-- Requisitos / Historias de usuario
-- ------------------------------------------------------------
create table if not exists public.requirements (
	id uuid primary key default gen_random_uuid(),
	code text not null unique,
	title text not null,
	role text not null default '',
	need text not null default '',
	benefit text not null default '',
	acceptance_criteria text not null default '',
	priority text not null default 'media',
	size text not null default 'M',
	status text not null default 'backlog',
	owner_id uuid default auth.uid() references public.profiles (id) on delete set null,
	task_id uuid references public.tasks (id) on delete set null,
	created_by uuid default auth.uid() references public.profiles (id) on delete set null,
	created_at timestamptz not null default now(),
	updated_at timestamptz not null default now(),
	constraint requirements_title_chk check (char_length(btrim(title)) between 3 and 200),
	constraint requirements_priority_chk check (priority in ('alta', 'media', 'baja')),
	constraint requirements_size_chk check (size in ('S', 'M', 'L')),
	constraint requirements_status_chk check (status in ('backlog', 'analizando', 'aprobado', 'en_progreso', 'hecho', 'rechazado'))
);

create index if not exists requirements_status_idx on public.requirements (status);
create index if not exists requirements_owner_id_idx on public.requirements (owner_id);
create index if not exists requirements_task_id_idx on public.requirements (task_id);

drop trigger if exists requirements_set_code on public.requirements;
create trigger requirements_set_code
	before insert on public.requirements
	for each row execute function public.assign_project_module_code('HU', 'public.requirement_code_seq');

drop trigger if exists requirements_touch_updated_at on public.requirements;
create trigger requirements_touch_updated_at
	before update on public.requirements
	for each row execute function public.touch_updated_at();

-- ------------------------------------------------------------
-- Riesgos: magnitud = probabilidad × impacto; prioridad por umbral.
-- ------------------------------------------------------------
create table if not exists public.risks (
	id uuid primary key default gen_random_uuid(),
	code text not null unique,
	title text not null,
	description text not null default '',
	probability numeric(4, 1) not null default 5,
	impact numeric(4, 1) not null default 5,
	magnitude numeric(6, 2) generated always as (probability * impact) stored,
	priority text generated always as (
		case
			when probability * impact >= 70 then 'alta'
			when probability * impact >= 40 then 'media'
			else 'baja'
		end
	) stored,
	mitigation text not null default '',
	contingency text not null default '',
	owner_id uuid default auth.uid() references public.profiles (id) on delete set null,
	status text not null default 'abierto',
	task_id uuid references public.tasks (id) on delete set null,
	created_by uuid default auth.uid() references public.profiles (id) on delete set null,
	created_at timestamptz not null default now(),
	updated_at timestamptz not null default now(),
	constraint risks_title_chk check (char_length(btrim(title)) between 3 and 200),
	constraint risks_probability_chk check (probability between 0 and 10),
	constraint risks_impact_chk check (impact between 0 and 10),
	constraint risks_status_chk check (status in ('abierto', 'mitigando', 'cerrado')),
	constraint risks_mitigation_chk check (char_length(btrim(mitigation)) > 0)
);

create index if not exists risks_priority_idx on public.risks (priority, magnitude desc);
create index if not exists risks_status_idx on public.risks (status);
create index if not exists risks_owner_id_idx on public.risks (owner_id);

drop trigger if exists risks_set_code on public.risks;
create trigger risks_set_code
	before insert on public.risks
	for each row execute function public.assign_project_module_code('RSK', 'public.risk_code_seq');

drop trigger if exists risks_touch_updated_at on public.risks;
create trigger risks_touch_updated_at
	before update on public.risks
	for each row execute function public.touch_updated_at();

-- ------------------------------------------------------------
-- Decisiones: contexto, alternativas, decisión, justificación,
-- consecuencias, riesgo y contingencia.
-- ------------------------------------------------------------
create table if not exists public.decisions (
	id uuid primary key default gen_random_uuid(),
	code text not null unique,
	title text not null,
	context text not null default '',
	alternatives text not null default '',
	decision text not null default '',
	justification text not null default '',
	consequences text not null default '',
	risks text not null default '',
	contingency text not null default '',
	status text not null default 'propuesta',
	decided_at date,
	owner_id uuid default auth.uid() references public.profiles (id) on delete set null,
	task_id uuid references public.tasks (id) on delete set null,
	created_by uuid default auth.uid() references public.profiles (id) on delete set null,
	created_at timestamptz not null default now(),
	updated_at timestamptz not null default now(),
	constraint decisions_title_chk check (char_length(btrim(title)) between 3 and 200),
	constraint decisions_status_chk check (status in ('propuesta', 'aceptada', 'rechazada', 'reemplazada'))
);

create index if not exists decisions_status_idx on public.decisions (status);
create index if not exists decisions_decided_at_idx on public.decisions (decided_at desc);

drop trigger if exists decisions_set_code on public.decisions;
create trigger decisions_set_code
	before insert on public.decisions
	for each row execute function public.assign_project_module_code('DEC', 'public.decision_code_seq');

drop trigger if exists decisions_touch_updated_at on public.decisions;
create trigger decisions_touch_updated_at
	before update on public.decisions
	for each row execute function public.touch_updated_at();

-- ------------------------------------------------------------
-- Reportes de avance
-- deliverables: [{ "name": "...", "planned": "...", "actual": "...", "accumulated": "..." }]
-- ------------------------------------------------------------
create table if not exists public.progress_reports (
	id uuid primary key default gen_random_uuid(),
	code text not null unique,
	title text not null,
	phase text not null default '',
	iteration text not null default '',
	report_number integer,
	period_start date,
	period_end date,
	achievements text not null default '',
	next_period text not null default '',
	deliverables jsonb not null default '[]'::jsonb,
	status text not null default 'borrador',
	owner_id uuid default auth.uid() references public.profiles (id) on delete set null,
	created_by uuid default auth.uid() references public.profiles (id) on delete set null,
	created_at timestamptz not null default now(),
	updated_at timestamptz not null default now(),
	constraint progress_reports_title_chk check (char_length(btrim(title)) between 3 and 200),
	constraint progress_reports_status_chk check (status in ('borrador', 'publicado')),
	constraint progress_reports_deliverables_chk check (jsonb_typeof(deliverables) = 'array'),
	constraint progress_reports_period_chk check (period_start is null or period_end is null or period_end >= period_start)
);

create index if not exists progress_reports_status_idx on public.progress_reports (status);
create index if not exists progress_reports_period_idx on public.progress_reports (period_start desc);

drop trigger if exists progress_reports_set_code on public.progress_reports;
create trigger progress_reports_set_code
	before insert on public.progress_reports
	for each row execute function public.assign_project_module_code('REP', 'public.report_code_seq');

drop trigger if exists progress_reports_touch_updated_at on public.progress_reports;
create trigger progress_reports_touch_updated_at
	before update on public.progress_reports
	for each row execute function public.touch_updated_at();

-- ------------------------------------------------------------
-- Incidencias: validar, canalizar a un área y resolver.
-- ------------------------------------------------------------
create table if not exists public.incidents (
	id uuid primary key default gen_random_uuid(),
	code text not null unique,
	title text not null,
	description text not null default '',
	severity text not null default 'media',
	status text not null default 'abierta',
	area text not null default '',
	reported_by uuid default auth.uid() references public.profiles (id) on delete set null,
	assigned_to uuid references public.profiles (id) on delete set null,
	task_id uuid references public.tasks (id) on delete set null,
	resolution text not null default '',
	validated_at timestamptz,
	resolved_at timestamptz,
	created_at timestamptz not null default now(),
	updated_at timestamptz not null default now(),
	constraint incidents_title_chk check (char_length(btrim(title)) between 3 and 200),
	constraint incidents_severity_chk check (severity in ('baja', 'media', 'alta', 'critica')),
	constraint incidents_status_chk check (status in ('abierta', 'validada', 'en_progreso', 'resuelta', 'cerrada')),
	constraint incidents_resolution_chk check (
		status not in ('resuelta', 'cerrada') or char_length(btrim(resolution)) > 0
	)
);

create index if not exists incidents_status_idx on public.incidents (status);
create index if not exists incidents_severity_idx on public.incidents (severity);
create index if not exists incidents_area_idx on public.incidents (area);
create index if not exists incidents_assigned_to_idx on public.incidents (assigned_to);

drop trigger if exists incidents_set_code on public.incidents;
create trigger incidents_set_code
	before insert on public.incidents
	for each row execute function public.assign_project_module_code('INC', 'public.incident_code_seq');

create or replace function public.incidents_before_write()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
	if new.status in ('validada', 'en_progreso', 'resuelta', 'cerrada') then
		new.validated_at := coalesce(new.validated_at, now());
	else
		new.validated_at := null;
	end if;

	if new.status in ('resuelta', 'cerrada') then
		new.resolved_at := coalesce(new.resolved_at, now());
	else
		new.resolved_at := null;
	end if;

	return new;
end;
$$;

drop trigger if exists incidents_before_write on public.incidents;
create trigger incidents_before_write
	before insert or update on public.incidents
	for each row execute function public.incidents_before_write();

drop trigger if exists incidents_touch_updated_at on public.incidents;
create trigger incidents_touch_updated_at
	before update on public.incidents
	for each row execute function public.touch_updated_at();

-- ------------------------------------------------------------
-- RLS: mismo patrón que acuerdos/documentos.
-- Patrón lee; lead y practicante escriben; solo lead borra.
-- ------------------------------------------------------------
alter table public.requirements enable row level security;
alter table public.risks enable row level security;
alter table public.decisions enable row level security;
alter table public.progress_reports enable row level security;
alter table public.incidents enable row level security;

do $$
declare
	t text;
begin
	foreach t in array array['requirements', 'risks', 'decisions', 'progress_reports', 'incidents']
	loop
		execute format('drop policy if exists %I on public.%I', t || '_select_team', t);
		execute format(
			'create policy %I on public.%I for select to authenticated using (public.current_profile_role() in (''lead'', ''practicante'', ''patron''))',
			t || '_select_team', t
		);

		execute format('drop policy if exists %I on public.%I', t || '_insert_team', t);
		execute format(
			'create policy %I on public.%I for insert to authenticated with check (public.current_profile_role() in (''lead'', ''practicante''))',
			t || '_insert_team', t
		);

		execute format('drop policy if exists %I on public.%I', t || '_update_team', t);
		execute format(
			'create policy %I on public.%I for update to authenticated using (public.current_profile_role() in (''lead'', ''practicante'')) with check (public.current_profile_role() in (''lead'', ''practicante''))',
			t || '_update_team', t
		);

		execute format('drop policy if exists %I on public.%I', t || '_delete_lead', t);
		execute format(
			'create policy %I on public.%I for delete to authenticated using (public.current_profile_role() = ''lead'')',
			t || '_delete_lead', t
		);
	end loop;
end;
$$;

-- ------------------------------------------------------------
-- Privilegios
-- ------------------------------------------------------------
revoke all on table public.requirements from anon, authenticated;
grant select on table public.requirements to authenticated;
grant insert (title, role, need, benefit, acceptance_criteria, priority, size, status, owner_id, task_id)
	on table public.requirements to authenticated;
grant update (title, role, need, benefit, acceptance_criteria, priority, size, status, owner_id, task_id)
	on table public.requirements to authenticated;
grant delete on table public.requirements to authenticated;

revoke all on table public.risks from anon, authenticated;
grant select on table public.risks to authenticated;
grant insert (title, description, probability, impact, mitigation, contingency, owner_id, status, task_id)
	on table public.risks to authenticated;
grant update (title, description, probability, impact, mitigation, contingency, owner_id, status, task_id)
	on table public.risks to authenticated;
grant delete on table public.risks to authenticated;

revoke all on table public.decisions from anon, authenticated;
grant select on table public.decisions to authenticated;
grant insert (title, context, alternatives, decision, justification, consequences, risks, contingency, status, decided_at, owner_id, task_id)
	on table public.decisions to authenticated;
grant update (title, context, alternatives, decision, justification, consequences, risks, contingency, status, decided_at, owner_id, task_id)
	on table public.decisions to authenticated;
grant delete on table public.decisions to authenticated;

revoke all on table public.progress_reports from anon, authenticated;
grant select on table public.progress_reports to authenticated;
grant insert (title, phase, iteration, report_number, period_start, period_end, achievements, next_period, deliverables, status, owner_id)
	on table public.progress_reports to authenticated;
grant update (title, phase, iteration, report_number, period_start, period_end, achievements, next_period, deliverables, status, owner_id)
	on table public.progress_reports to authenticated;
grant delete on table public.progress_reports to authenticated;

revoke all on table public.incidents from anon, authenticated;
grant select on table public.incidents to authenticated;
grant insert (title, description, severity, status, area, reported_by, assigned_to, task_id, resolution)
	on table public.incidents to authenticated;
grant update (title, description, severity, status, area, assigned_to, task_id, resolution)
	on table public.incidents to authenticated;
grant delete on table public.incidents to authenticated;

revoke all on sequence public.requirement_code_seq from anon, authenticated;
revoke all on sequence public.risk_code_seq from anon, authenticated;
revoke all on sequence public.decision_code_seq from anon, authenticated;
revoke all on sequence public.report_code_seq from anon, authenticated;
revoke all on sequence public.incident_code_seq from anon, authenticated;
grant usage, select on sequence public.requirement_code_seq to authenticated;
grant usage, select on sequence public.risk_code_seq to authenticated;
grant usage, select on sequence public.decision_code_seq to authenticated;
grant usage, select on sequence public.report_code_seq to authenticated;
grant usage, select on sequence public.incident_code_seq to authenticated;

commit;

-- ============================================================
-- 20261214001000_project_module_hardening.sql
-- ============================================================

-- ============================================================
-- FlowDesk · Endurecimiento de módulos de proyecto
-- Evita que un usuario autenticado falsifique el autor de una incidencia.
-- ============================================================
begin;

-- `reported_by` nace con default auth.uid() y no debe poder fijarse desde el cliente.
revoke insert (reported_by) on table public.incidents from authenticated;

drop policy if exists incidents_insert_team on public.incidents;
create policy incidents_insert_team
	on public.incidents
	for insert
	to authenticated
	with check (
		public.current_profile_role() in ('lead', 'practicante')
		and reported_by = auth.uid()
	);

commit;

-- ============================================================
-- 20261214001100_developer_role_and_cleanup.sql
-- ============================================================

-- ============================================================
-- FlowDesk · FASE 5 · 0011 Rol desarrollador y limpieza
-- - Retira Reportes de avance e Incidencias (FASE 5 acotada).
-- - Añade el rol 'desarrollador' (sustituye al antiguo practicante).
-- - Actualiza las políticas RLS existentes que mencionan al rol.
-- ============================================================

begin;

-- 1. Quitar las dos tablas que ya no forman parte del producto.
drop table if exists public.progress_reports cascade;
drop table if exists public.incidents cascade;

-- 2. Ampliar el role check y migrar el rol heredado.
alter table public.profiles drop constraint if exists profiles_role_chk;
alter table public.profiles
	add constraint profiles_role_chk
	check (role in ('lead', 'practicante', 'desarrollador', 'patron'));

update public.profiles
set role = 'desarrollador'
where role = 'practicante';

-- 3. Los usuarios nuevos nacen como desarrollador.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
	v_display_name text;
begin
	v_display_name := nullif(btrim(coalesce(new.raw_user_meta_data ->> 'display_name', '')), '');

	if v_display_name is null or char_length(v_display_name) = 0 then
		v_display_name := split_part(coalesce(new.email, ''), '@', 1);
	end if;

	if v_display_name is null or char_length(v_display_name) = 0 then
		v_display_name := 'usuario';
	end if;

	v_display_name := left(v_display_name, 80);

	insert into public.profiles (id, display_name, role)
	values (new.id, v_display_name, 'desarrollador')
	on conflict (id) do nothing;

	return new;
end;
$$;

-- 4. Reescribir las políticas RLS que son lists de roles.
--    Todas las expresiones existentes usan ARRAY['lead', 'practicante', ...],
--    así que ampliar el array es suficiente y conserva el resto de la regla.
do $$
declare
	p record;
	v_qual text;
	v_check text;
begin
	for p in
		select schemaname, tablename, policyname, cmd, qual, with_check
		from pg_policies
		where schemaname = 'public'
			and (coalesce(qual, '') like '%practicante%' or coalesce(with_check, '') like '%practicante%')
	loop
		v_qual := replace(coalesce(p.qual, ''), '''practicante''::text', '''practicante''::text, ''desarrollador''::text');
		v_check := replace(coalesce(p.with_check, ''), '''practicante''::text', '''practicante''::text, ''desarrollador''::text');

		if p.cmd = 'INSERT' then
			execute format('alter policy %I on %I.%I with check (%s)', p.policyname, p.schemaname, p.tablename, v_check);
		elsif p.cmd in ('SELECT', 'DELETE') then
			execute format('alter policy %I on %I.%I using (%s)', p.policyname, p.schemaname, p.tablename, v_qual);
		else
			execute format('alter policy %I on %I.%I using (%s) with check (%s)', p.policyname, p.schemaname, p.tablename, v_qual, v_check);
		end if;
	end loop;
end;
$$;

commit;

-- ============================================================
-- 20261214001200_task_pending_and_lead_user_creation.sql
-- ============================================================

-- ============================================================
-- KanBea · 0012
-- 1. Campo "pending" en las tarjetas.
-- 2. El lead puede crear usuarios del equipo desde la aplicación.
--    La función es SECURITY DEFINER y valida el rol del llamante.
-- ============================================================

alter table public.tasks
	add column if not exists pending boolean not null default false;

create or replace function public.create_team_member(
	p_email text,
	p_display_name text,
	p_role text default 'desarrollador'
)
returns uuid
language plpgsql
security definer
set search_path = public, auth, extensions, pg_temp
as $$
declare
	v_id uuid := gen_random_uuid();
	v_email text := lower(btrim(coalesce(p_email, '')));
	v_name text := btrim(coalesce(p_display_name, ''));
	v_role text := coalesce(nullif(btrim(p_role), ''), 'desarrollador');
begin
	if public.current_profile_role() is distinct from 'lead' then
		raise exception 'Solo el lead puede crear usuarios.'
			using errcode = '42501';
	end if;

	if v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
		raise exception 'Escribe un correo válido.'
			using errcode = '22023';
	end if;

	if char_length(v_name) < 2 or char_length(v_name) > 80 then
		raise exception 'El nombre debe tener entre 2 y 80 caracteres.'
			using errcode = '22023';
	end if;

	if v_role not in ('lead', 'desarrollador', 'practicante') then
		raise exception 'El rol no es válido.'
			using errcode = '22023';
	end if;

	if exists (
		select 1 from auth.users u
		where lower(u.email) = v_email
	) then
		raise exception 'Ya existe una cuenta con ese correo.'
			using errcode = '23505';
	end if;

	insert into auth.users (
		instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
		confirmation_token, recovery_token, email_change_token_new, email_change,
		email_change_token_current, last_sign_in_at, raw_app_meta_data, raw_user_meta_data,
		created_at, updated_at, phone_change, phone_change_token, email_change_confirm_status,
		reauthentication_token, is_sso_user, is_anonymous
	) values (
		'00000000-0000-0000-0000-000000000000',
		v_id,
		'authenticated',
		'authenticated',
		v_email,
		null,
		now(),
		gen_random_uuid()::text,
		gen_random_uuid()::text,
		gen_random_uuid()::text,
		'',
		gen_random_uuid()::text,
		null,
		'{"provider":"email","providers":["email"]}'::jsonb,
		jsonb_build_object('display_name', v_name),
		now(),
		now(),
		'',
		'',
		0,
		gen_random_uuid()::text,
		false,
		false
	);

	insert into auth.identities (
		id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at
	) values (
		gen_random_uuid(),
		v_id,
		jsonb_build_object(
			'sub', v_id::text,
			'email', v_email,
			'email_verified', true,
			'phone_verified', false
		),
		'email',
		v_id::text,
		null,
		now(),
		now()
	);

	insert into public.profiles (id, display_name, role)
	values (v_id, v_name, v_role)
	on conflict (id) do update
		set display_name = excluded.display_name,
			role = excluded.role;

	return v_id;
end;
$$;

revoke all on function public.create_team_member(text, text, text) from public;
grant execute on function public.create_team_member(text, text, text) to authenticated;

-- ============================================================
-- 20261214001300_team_roles.sql
-- ============================================================

-- ============================================================
-- KanBea · 0013
-- Catálogo de roles de equipo de desarrollo + asignación múltiple.
-- `profiles.role` sigue siendo el rol de acceso (lead/desarrollador/patrón).
-- `team_roles` y `profile_roles` describen especialidades del equipo.
-- Solo el lead puede modificar el catálogo o asignar roles.
-- ============================================================

create table if not exists public.team_roles (
	key text primary key check (key ~ '^[a-z][a-z0-9_]*$'),
	name text not null unique check (char_length(btrim(name)) between 2 and 60),
	description text not null default '',
	category text not null default 'general',
	sort_order integer not null default 0,
	created_at timestamptz not null default now()
);

insert into public.team_roles (key, name, description, category, sort_order) values
	('lead', 'Lead técnico', 'Coordina el flujo, las prioridades y las decisiones técnicas.', 'gestión', 10),
	('developer', 'Desarrollador', 'Implementa y mantiene el producto en general.', 'desarrollo', 20),
	('frontend', 'Frontend', 'Interfaces, componentes, estilos y accesibilidad.', 'desarrollo', 30),
	('backend', 'Backend', 'APIs, lógica de negocio, datos e integraciones.', 'desarrollo', 40),
	('fullstack', 'Full Stack', 'Trabaja de punta a punta en frontend y backend.', 'desarrollo', 50),
	('ui_ux', 'UI/UX', 'Investigación, experiencia e interfaz de usuario.', 'diseño', 60),
	('qa', 'QA', 'Pruebas, calidad y criterios de aceptación.', 'calidad', 70),
	('devops', 'DevOps', 'Infraestructura, despliegues y observabilidad.', 'operación', 80),
	('database', 'Bases de datos', 'Modelado, consultas y rendimiento de datos.', 'datos', 90),
	('data', 'Datos', 'Análisis, métricas y visualización de datos.', 'datos', 100),
	('security', 'Seguridad', 'Accesos, riesgos y buenas prácticas.', 'seguridad', 110),
	('mobile', 'Mobile', 'Aplicaciones móviles.', 'desarrollo', 120),
	('product', 'Producto', 'Descubrimiento, alcance y priorización.', 'gestión', 130),
	('agile', 'Scrum/Agile', 'Facilita el proceso y las ceremonias.', 'gestión', 140),
	('tech_writer', 'Documentación técnica', 'Documentación, guías y estándares.', 'documentación', 150)
on conflict (key) do update
	set name = excluded.name,
		description = excluded.description,
		category = excluded.category,
		sort_order = excluded.sort_order;

create table if not exists public.profile_roles (
	profile_id uuid not null references public.profiles (id) on delete cascade,
	role_key text not null references public.team_roles (key) on delete restrict,
	assigned_by uuid references public.profiles (id) on delete set null,
	assigned_at timestamptz not null default now(),
	primary key (profile_id, role_key)
);

create index if not exists profile_roles_role_key_idx on public.profile_roles (role_key);

-- Roles para los perfiles existentes: lead -> lead, resto -> developer.
insert into public.profile_roles (profile_id, role_key, assigned_by)
select p.id,
	case when p.role = 'lead' then 'lead' else 'developer' end,
	p.id
from public.profiles p
where exists (
	select 1 from public.team_roles t
	where t.key = case when p.role = 'lead' then 'lead' else 'developer' end
)
on conflict (profile_id, role_key) do nothing;

-- Los perfiles nuevos reciben un rol por defecto.
create or replace function public.assign_default_team_role()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
	insert into public.profile_roles (profile_id, role_key, assigned_by)
	values (
		new.id,
		case when new.role = 'lead' then 'lead' else 'developer' end,
		auth.uid()
	)
	on conflict (profile_id, role_key) do nothing;
	return new;
end;
$$;

drop trigger if exists profiles_default_team_role on public.profiles;
create trigger profiles_default_team_role
	after insert on public.profiles
	for each row execute function public.assign_default_team_role();

-- Reemplaza los roles de especialidad de un perfil. Solo el lead puede hacerlo.
create or replace function public.replace_profile_roles(
	p_profile_id uuid,
	p_role_keys text[]
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
	v_keys text[] := coalesce(p_role_keys, '{}'::text[]);
begin
	if public.current_profile_role() is distinct from 'lead' then
		raise exception 'Solo el lead puede asignar roles de equipo.'
			using errcode = '42501';
	end if;

	if not exists (select 1 from public.profiles where id = p_profile_id) then
		raise exception 'El perfil no existe.'
			using errcode = '22023';
	end if;

	if exists (
		select 1
		from unnest(v_keys) as u(role_key)
		where not exists (select 1 from public.team_roles t where t.key = u.role_key)
	) then
		raise exception 'Uno de los roles no existe en el catálogo.'
			using errcode = '22023';
	end if;

	delete from public.profile_roles where profile_id = p_profile_id;

	insert into public.profile_roles (profile_id, role_key, assigned_by)
	select p_profile_id, distinct_keys.role_key, auth.uid()
	from (select distinct unnest(v_keys) as role_key) as distinct_keys
	where exists (select 1 from public.team_roles t where t.key = distinct_keys.role_key);
end;
$$;

revoke all on function public.assign_default_team_role() from public;
revoke all on function public.replace_profile_roles(uuid, text[]) from public;
grant execute on function public.replace_profile_roles(uuid, text[]) to authenticated;

-- RLS
alter table public.team_roles enable row level security;
alter table public.profile_roles enable row level security;

drop policy if exists team_roles_select_team on public.team_roles;
create policy team_roles_select_team
	on public.team_roles for select to authenticated
	using (public.current_profile_role() in ('lead', 'desarrollador', 'practicante', 'patron'));

drop policy if exists team_roles_manage_lead on public.team_roles;
create policy team_roles_manage_lead
	on public.team_roles for all to authenticated
	using (public.current_profile_role() = 'lead')
	with check (public.current_profile_role() = 'lead');

drop policy if exists profile_roles_select_team on public.profile_roles;
create policy profile_roles_select_team
	on public.profile_roles for select to authenticated
	using (public.current_profile_role() in ('lead', 'desarrollador', 'practicante', 'patron'));

drop policy if exists profile_roles_manage_lead on public.profile_roles;
create policy profile_roles_manage_lead
	on public.profile_roles for all to authenticated
	using (public.current_profile_role() = 'lead')
	with check (public.current_profile_role() = 'lead');

revoke all on table public.team_roles from anon;
revoke all on table public.profile_roles from anon;
grant select, insert, update, delete on table public.team_roles to authenticated;
grant select, insert, update, delete on table public.profile_roles to authenticated;

-- ============================================================
-- 20261216001400_lector_docs_role.sql
-- ============================================================

-- ============================================================
-- KanBea · 0014
-- Rol 'lector': una cuenta que solo puede ver la sección de
-- Documentación. No puede abrir tareas, revisiones, proyectos,
-- acuerdos, feedback ni administrar usuarios.
-- ============================================================

begin;

-- 1. Ampliar el role check del perfil.
alter table public.profiles drop constraint if exists profiles_role_chk;
alter table public.profiles
	add constraint profiles_role_chk
	check (role in ('lead', 'practicante', 'desarrollador', 'patron', 'lector'));

-- 2. El lector necesita leer los perfiles para mostrar el autor de
--    cada documento (la lista de documentación hace join con profiles).
drop policy if exists profiles_select_team on public.profiles;
create policy profiles_select_team on public.profiles
	for select to authenticated
	using (public.current_profile_role() in ('lead', 'practicante', 'desarrollador', 'patron', 'lector'));

-- 3. El lector solo lee documentos (todos los tipos). No hereda
--    insert/update/delete: esas políticas siguen sin mencionarlo.
drop policy if exists documents_select_team_or_patron on public.documents;
create policy documents_select_team_or_patron on public.documents
	for select to authenticated
	using (
		public.current_profile_role() in ('lead', 'practicante', 'desarrollador', 'lector')
		or (
			public.current_profile_role() = 'patron'
			and type in ('charter', 'decision', 'risk')
		)
	);

-- 4. El lead puede crear cuentas con el rol 'lector'.
create or replace function public.create_team_member(
	p_email text,
	p_display_name text,
	p_role text default 'desarrollador'
)
returns uuid
language plpgsql
security definer
set search_path = public, auth, extensions, pg_temp
as $$
declare
	v_id uuid := gen_random_uuid();
	v_email text := lower(btrim(coalesce(p_email, '')));
	v_name text := btrim(coalesce(p_display_name, ''));
	v_role text := coalesce(nullif(btrim(p_role), ''), 'desarrollador');
begin
	if public.current_profile_role() is distinct from 'lead' then
		raise exception 'Solo el lead puede crear usuarios.'
			using errcode = '42501';
	end if;

	if v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
		raise exception 'Escribe un correo válido.'
			using errcode = '22023';
	end if;

	if char_length(v_name) < 2 or char_length(v_name) > 80 then
		raise exception 'El nombre debe tener entre 2 y 80 caracteres.'
			using errcode = '22023';
	end if;

	if v_role not in ('lead', 'desarrollador', 'practicante', 'lector') then
		raise exception 'El rol no es válido.'
			using errcode = '22023';
	end if;

	if exists (
		select 1 from auth.users u
		where lower(u.email) = v_email
	) then
		raise exception 'Ya existe una cuenta con ese correo.'
			using errcode = '23505';
	end if;

	insert into auth.users (
		instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
		confirmation_token, recovery_token, email_change_token_new, email_change,
		email_change_token_current, last_sign_in_at, raw_app_meta_data, raw_user_meta_data,
		created_at, updated_at, phone_change, phone_change_token, email_change_confirm_status,
		reauthentication_token, is_sso_user, is_anonymous
	) values (
		'00000000-0000-0000-0000-000000000000',
		v_id,
		'authenticated',
		'authenticated',
		v_email,
		null,
		now(),
		gen_random_uuid()::text,
		gen_random_uuid()::text,
		gen_random_uuid()::text,
		'',
		gen_random_uuid()::text,
		null,
		'{"provider":"email","providers":["email"]}'::jsonb,
		jsonb_build_object('display_name', v_name),
		now(),
		now(),
		'',
		'',
		0,
		gen_random_uuid()::text,
		false,
		false
	);

	insert into auth.identities (
		id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at
	) values (
		gen_random_uuid(),
		v_id,
		jsonb_build_object(
			'sub', v_id::text,
			'email', v_email,
			'email_verified', true,
			'phone_verified', false
		),
		'email',
		v_id::text,
		null,
		now(),
		now()
	);

	insert into public.profiles (id, display_name, role)
	values (v_id, v_name, v_role)
	on conflict (id) do update
		set display_name = excluded.display_name,
			role = excluded.role;

	return v_id;
end;
$$;

revoke all on function public.create_team_member(text, text, text) from public;
grant execute on function public.create_team_member(text, text, text) to authenticated;

commit;

-- ============================================================
-- 20261216001500_member_password_and_profile_edit.sql
-- ============================================================

-- ============================================================
-- KanBea · 0015
-- Contraseña inicial para las cuentas nuevas y edición de
-- perfiles por parte del lead (nombre, correo, rol y contraseña).
-- ============================================================

begin;

-- 1. Crear cuentas con contraseña inicial (por defecto FlowDesk123!).
--    Se reemplaza la firma anterior de 3 argumentos.
drop function if exists public.create_team_member(text, text, text);

create or replace function public.create_team_member(
	p_email text,
	p_display_name text,
	p_role text default 'desarrollador',
	p_password text default 'FlowDesk123!'
)
returns uuid
language plpgsql
security definer
set search_path = public, auth, extensions, pg_temp
as $$
declare
	v_id uuid := gen_random_uuid();
	v_email text := lower(btrim(coalesce(p_email, '')));
	v_name text := btrim(coalesce(p_display_name, ''));
	v_role text := coalesce(nullif(btrim(p_role), ''), 'desarrollador');
	v_password text := coalesce(nullif(p_password, ''), 'FlowDesk123!');
begin
	if public.current_profile_role() is distinct from 'lead' then
		raise exception 'Solo el lead puede crear usuarios.'
			using errcode = '42501';
	end if;

	if v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
		raise exception 'Escribe un correo válido.'
			using errcode = '22023';
	end if;

	if char_length(v_name) < 2 or char_length(v_name) > 80 then
		raise exception 'El nombre debe tener entre 2 y 80 caracteres.'
			using errcode = '22023';
	end if;

	if v_role not in ('lead', 'desarrollador', 'practicante', 'lector') then
		raise exception 'El rol no es válido.'
			using errcode = '22023';
	end if;

	if char_length(v_password) < 8 or char_length(v_password) > 72 then
		raise exception 'La contraseña debe tener entre 8 y 72 caracteres.'
			using errcode = '22023';
	end if;

	if exists (
		select 1 from auth.users u
		where lower(u.email) = v_email
	) then
		raise exception 'Ya existe una cuenta con ese correo.'
			using errcode = '23505';
	end if;

	insert into auth.users (
		instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
		confirmation_token, recovery_token, email_change_token_new, email_change,
		email_change_token_current, last_sign_in_at, raw_app_meta_data, raw_user_meta_data,
		created_at, updated_at, phone_change, phone_change_token, email_change_confirm_status,
		reauthentication_token, is_sso_user, is_anonymous
	) values (
		'00000000-0000-0000-0000-000000000000',
		v_id,
		'authenticated',
		'authenticated',
		v_email,
		extensions.crypt(v_password, extensions.gen_salt('bf')),
		now(),
		gen_random_uuid()::text,
		gen_random_uuid()::text,
		gen_random_uuid()::text,
		'',
		gen_random_uuid()::text,
		null,
		'{"provider":"email","providers":["email"]}'::jsonb,
		jsonb_build_object('display_name', v_name),
		now(),
		now(),
		'',
		'',
		0,
		gen_random_uuid()::text,
		false,
		false
	);

	insert into auth.identities (
		id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at
	) values (
		gen_random_uuid(),
		v_id,
		jsonb_build_object(
			'sub', v_id::text,
			'email', v_email,
			'email_verified', true,
			'phone_verified', false
		),
		'email',
		v_id::text,
		null,
		now(),
		now()
	);

	insert into public.profiles (id, display_name, role)
	values (v_id, v_name, v_role)
	on conflict (id) do update
		set display_name = excluded.display_name,
			role = excluded.role;

	return v_id;
end;
$$;

revoke all on function public.create_team_member(text, text, text, text) from public;
grant execute on function public.create_team_member(text, text, text, text) to authenticated;

-- 2. El lead puede editar los datos de cualquier perfil y restablecer
--    su contraseña. La contraseña es opcional: si viene vacía o NULL,
--    se conserva la actual.
create or replace function public.update_team_member(
	p_profile_id uuid,
	p_display_name text,
	p_email text,
	p_role text,
	p_password text default null
)
returns void
language plpgsql
security definer
set search_path = public, auth, extensions, pg_temp
as $$
declare
	v_name text := btrim(coalesce(p_display_name, ''));
	v_email text := lower(btrim(coalesce(p_email, '')));
	v_role text := coalesce(nullif(btrim(p_role), ''), 'desarrollador');
	v_current_role text;
	v_old_email text;
	v_has_password boolean := p_password is not null and p_password <> '';
begin
	if public.current_profile_role() is distinct from 'lead' then
		raise exception 'Solo el lead puede editar usuarios.'
			using errcode = '42501';
	end if;

	select p.role into v_current_role
	from public.profiles p
	where p.id = p_profile_id;

	if not found then
		raise exception 'No se encontró la cuenta.'
			using errcode = 'P0002';
	end if;

	select u.email into v_old_email
	from auth.users u
	where u.id = p_profile_id;

	if v_old_email is null then
		raise exception 'No se encontró la cuenta.'
			using errcode = 'P0002';
	end if;

	if char_length(v_name) < 2 or char_length(v_name) > 80 then
		raise exception 'El nombre debe tener entre 2 y 80 caracteres.'
			using errcode = '22023';
	end if;

	if v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
		raise exception 'Escribe un correo válido.'
			using errcode = '22023';
	end if;

	if v_role not in ('lead', 'desarrollador', 'practicante', 'patron', 'lector') then
		raise exception 'El rol no es válido.'
			using errcode = '22023';
	end if;

	if v_role <> v_current_role and p_profile_id = auth.uid() then
		raise exception 'No puedes cambiar tu propio rol.'
			using errcode = '22023';
	end if;

	if v_current_role = 'lead' and v_role <> 'lead' and not exists (
		select 1 from public.profiles p
		where p.role = 'lead' and p.id <> p_profile_id
	) then
		raise exception 'Debe quedar al menos un lead.'
			using errcode = '22023';
	end if;

	if v_has_password and (char_length(p_password) < 8 or char_length(p_password) > 72) then
		raise exception 'La contraseña debe tener entre 8 y 72 caracteres.'
			using errcode = '22023';
	end if;

	if exists (
		select 1 from auth.users u
		where lower(u.email) = v_email and u.id <> p_profile_id
	) then
		raise exception 'Ya existe una cuenta con ese correo.'
			using errcode = '23505';
	end if;

	update public.profiles
	set display_name = v_name,
		role = v_role
	where id = p_profile_id;

	update auth.users
	set email = v_email,
		raw_user_meta_data = jsonb_set(
			coalesce(raw_user_meta_data, '{}'::jsonb),
			'{display_name}',
			to_jsonb(v_name),
			true
		),
		encrypted_password = case
			when v_has_password then extensions.crypt(p_password, extensions.gen_salt('bf'))
			else encrypted_password
		end,
		updated_at = now()
	where id = p_profile_id;

	if v_email <> lower(v_old_email) then
		update auth.identities
		set identity_data = jsonb_set(
				coalesce(identity_data, '{}'::jsonb),
				'{email}',
				to_jsonb(v_email),
				true
			),
			updated_at = now()
		where user_id = p_profile_id and provider = 'email';
	end if;
end;
$$;

revoke all on function public.update_team_member(uuid, text, text, text, text) from public;
grant execute on function public.update_team_member(uuid, text, text, text, text) to authenticated;

-- 3. Listado de miembros con su correo (el correo vive en auth.users,
--    que no es legible desde el navegador). Solo el lead.
create or replace function public.list_team_members()
returns table (
	id uuid,
	display_name text,
	role text,
	email text,
	created_at timestamptz
)
language plpgsql
security definer
set search_path = public, auth, extensions, pg_temp
as $$
begin
	if public.current_profile_role() is distinct from 'lead' then
		raise exception 'Solo el lead puede ver los usuarios.'
			using errcode = '42501';
	end if;

	return query
		select p.id, p.display_name, p.role, u.email::text, p.created_at
		from public.profiles p
		join auth.users u on u.id = p.id
		order by p.created_at, p.id;
end;
$$;

revoke all on function public.list_team_members() from public;
grant execute on function public.list_team_members() to authenticated;

commit;
