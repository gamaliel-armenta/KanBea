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
