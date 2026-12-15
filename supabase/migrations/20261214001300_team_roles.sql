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
