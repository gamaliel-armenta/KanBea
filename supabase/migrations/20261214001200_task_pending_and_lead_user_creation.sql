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
