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
