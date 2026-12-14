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
