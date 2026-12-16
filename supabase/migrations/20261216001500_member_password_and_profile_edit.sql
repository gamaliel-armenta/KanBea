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
