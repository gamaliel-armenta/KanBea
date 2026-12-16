import { fail } from '@sveltejs/kit';
import type { Actions, PageServerLoad } from './$types';

const ROLES = ['desarrollador', 'practicante', 'lector'] as const;
const EDIT_ROLES = ['lead', 'desarrollador', 'practicante', 'patron', 'lector'] as const;
const DEFAULT_PASSWORD = 'FlowDesk123!';
const EMAIL_PATTERN = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

type TeamUser = { id: string; display_name: string; role: string; email: string };

function friendlyError(raw: string, scope: 'create' | 'update' = 'create'): string {
	if (raw.includes('Solo el lead')) {
		return scope === 'create'
			? 'Solo el lead puede crear usuarios.'
			: 'Solo el lead puede editar usuarios.';
	}
	if (raw.includes('No se encontró')) return 'No encontramos esa cuenta.';
	if (raw.includes('Ya existe')) return 'Ya hay una cuenta con ese correo.';
	if (raw.includes('contraseña')) return 'La contraseña debe tener entre 8 y 72 caracteres.';
	if (raw.includes('al menos un lead')) return 'Debe quedar al menos un lead.';
	if (raw.includes('tu propio rol')) return 'No puedes cambiar tu propio rol.';
	if (raw.includes('correo')) return 'Escribe un correo válido.';
	if (raw.includes('nombre')) return 'El nombre debe tener entre 2 y 80 caracteres.';
	if (raw.includes('rol')) return 'Elige un rol válido.';
	return scope === 'create'
		? 'No pudimos crear la cuenta. Intenta de nuevo en un momento.'
		: 'No pudimos guardar los cambios. Intenta de nuevo en un momento.';
}

export const load: PageServerLoad = async ({ locals }) => {
	const { data: me } = await locals.supabase
		.from('profiles')
		.select('role')
		.eq('id', locals.user!.id)
		.maybeSingle();

	if (me?.role !== 'lead') {
		return {
			allowed: false,
			users: [] as TeamUser[],
			roles: [] as { key: string; name: string; description: string; category: string }[],
			roleAssignments: {} as Record<string, string[]>,
			loadError: null as string | null
		};
	}

	const [profilesResult, rolesResult, assignmentsResult, membersResult] = await Promise.all([
		locals.supabase
			.from('profiles')
			.select('id, display_name, role')
			.order('created_at', { ascending: true }),
		locals.supabase
			.from('team_roles')
			.select('key, name, description, category')
			.order('sort_order', { ascending: true }),
		locals.supabase.from('profile_roles').select('profile_id, role_key'),
		locals.supabase.rpc('list_team_members')
	]);

	const roleAssignments: Record<string, string[]> = {};
	for (const row of assignmentsResult.data ?? []) {
		const list = roleAssignments[row.profile_id] ?? (roleAssignments[row.profile_id] = []);
		list.push(row.role_key);
	}

	const memberRows = (membersResult.data ?? []) as {
		id: string;
		display_name: string;
		role: string;
		email: string | null;
	}[];
	const emailsById = new Map(memberRows.map((member) => [member.id, member.email ?? '']));

	return {
		allowed: true,
		users: (profilesResult.data ?? []).map((profile) => ({
			id: profile.id,
			display_name: profile.display_name,
			role: profile.role,
			email: emailsById.get(profile.id) ?? ''
		})) as TeamUser[],
		roles: (rolesResult.data ?? []) as {
			key: string;
			name: string;
			description: string;
			category: string;
		}[],
		roleAssignments,
		loadError:
			profilesResult.error?.message ??
			rolesResult.error?.message ??
			assignmentsResult.error?.message ??
			membersResult.error?.message ??
			null
	};
};

export const actions: Actions = {
	create: async ({ request, locals }) => {
		const form = await request.formData();
		const email = String(form.get('email') ?? '').trim().toLowerCase();
		const displayName = String(form.get('display_name') ?? '').trim();
		const role = String(form.get('role') ?? 'desarrollador');
		const rawPassword = String(form.get('password') ?? '');
		const password = rawPassword.length === 0 ? DEFAULT_PASSWORD : rawPassword;

		const values = { emailValue: email, nameValue: displayName, roleValue: role };

		if (!EMAIL_PATTERN.test(email)) {
			return fail(400, { ...values, error: 'Escribe un correo válido.' });
		}
		if (displayName.length < 2 || displayName.length > 80) {
			return fail(400, { ...values, error: 'El nombre debe tener entre 2 y 80 caracteres.' });
		}
		if (!ROLES.includes(role as (typeof ROLES)[number])) {
			return fail(400, { ...values, error: 'Elige un rol válido.' });
		}
		if (password.length < 8 || password.length > 72) {
			return fail(400, { ...values, error: 'La contraseña debe tener entre 8 y 72 caracteres.' });
		}

		const { data, error } = await locals.supabase.rpc('create_team_member', {
			p_email: email,
			p_display_name: displayName,
			p_role: role,
			p_password: password
		});

		if (error) {
			return fail(400, { ...values, error: friendlyError(error.message) });
		}

		return {
			success: true,
			createdName: displayName,
			emailValue: email,
			nameValue: '',
			roleValue: 'desarrollador',
			createdId: String(data),
			usedDefaultPassword: rawPassword.length === 0
		};
	},

	update: async ({ request, locals }) => {
		const formData = await request.formData();
		const profileId = String(formData.get('profile_id') ?? '');
		const displayName = String(formData.get('display_name') ?? '').trim();
		const email = String(formData.get('email') ?? '').trim().toLowerCase();
		const role = String(formData.get('role') ?? '');
		const rawPassword = String(formData.get('password') ?? '');
		const password = rawPassword.length === 0 ? null : rawPassword;

		if (!profileId) {
			return fail(400, { memberError: 'No encontramos esa cuenta.', profileId });
		}
		if (!EMAIL_PATTERN.test(email)) {
			return fail(400, { memberError: 'Escribe un correo válido.', profileId });
		}
		if (displayName.length < 2 || displayName.length > 80) {
			return fail(400, {
				memberError: 'El nombre debe tener entre 2 y 80 caracteres.',
				profileId
			});
		}
		if (!EDIT_ROLES.includes(role as (typeof EDIT_ROLES)[number])) {
			return fail(400, { memberError: 'Elige un rol válido.', profileId });
		}
		if (password !== null && (password.length < 8 || password.length > 72)) {
			return fail(400, {
				memberError: 'La contraseña debe tener entre 8 y 72 caracteres.',
				profileId
			});
		}

		const { error } = await locals.supabase.rpc('update_team_member', {
			p_profile_id: profileId,
			p_display_name: displayName,
			p_email: email,
			p_role: role,
			p_password: password
		});

		if (error) {
			return fail(400, { memberError: friendlyError(error.message, 'update'), profileId });
		}

		return {
			memberSuccess: true,
			profileId,
			memberName: displayName,
			memberPasswordChanged: password !== null
		};
	},

	setRoles: async ({ request, locals }) => {
		const formData = await request.formData();
		const profileId = String(formData.get('profile_id') ?? '');
		const roleKeys = formData.getAll('role_keys').map(String);

		const { data: me } = await locals.supabase
			.from('profiles')
			.select('role')
			.eq('id', locals.user!.id)
			.maybeSingle();

		if (me?.role !== 'lead') {
			return fail(403, { rolesError: 'Solo el lead puede asignar roles de equipo.', profileId });
		}

		const { error } = await locals.supabase.rpc('replace_profile_roles', {
			p_profile_id: profileId,
			p_role_keys: roleKeys
		});

		if (error) {
			return fail(400, {
				rolesError: 'No pudimos guardar los roles. Intenta de nuevo.',
				profileId,
				detail: error.message
			});
		}

		return { rolesSuccess: true, profileId, detail: null };
	}
};
