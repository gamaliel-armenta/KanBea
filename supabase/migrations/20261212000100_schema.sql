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
