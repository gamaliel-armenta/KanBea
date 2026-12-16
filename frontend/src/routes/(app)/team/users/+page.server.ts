import { fail } from '@sveltejs/kit';
import type { Actions, PageServerLoad } from './$types';

const ROLES = ['desarrollador', 'practicante', 'lector'] as const;

function friendlyError(raw: string): string {
	if (raw.includes('Solo el lead')) return 'Solo el lead puede crear usuarios.';
	if (raw.includes('Ya existe')) return 'Ya hay una cuenta con ese correo.';
	if (raw.includes('correo')) return 'Escribe un correo válido.';
	if (raw.includes('nombre')) return 'El nombre debe tener entre 2 y 80 caracteres.';
	if (raw.includes('rol')) return 'Elige un rol válido.';
	return 'No pudimos crear la cuenta. Intenta de nuevo en un momento.';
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
			users: [] as { id: string; display_name: string; role: string }[],
			roles: [] as { key: string; name: string; description: string; category: string }[],
			roleAssignments: {} as Record<string, string[]>,
			loadError: null as string | null
		};
	}

	const [profilesResult, rolesResult, assignmentsResult] = await Promise.all([
		locals.supabase
			.from('profiles')
			.select('id, display_name, role')
			.order('created_at', { ascending: true }),
		locals.supabase
			.from('team_roles')
			.select('key, name, description, category')
			.order('sort_order', { ascending: true }),
		locals.supabase.from('profile_roles').select('profile_id, role_key')
	]);

	const roleAssignments: Record<string, string[]> = {};
	for (const row of assignmentsResult.data ?? []) {
		const list = roleAssignments[row.profile_id] ?? (roleAssignments[row.profile_id] = []);
		list.push(row.role_key);
	}

	return {
		allowed: true,
		users: (profilesResult.data ?? []) as { id: string; display_name: string; role: string }[],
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
			null
	};
};

export const actions: Actions = {
	create: async ({ request, locals }) => {
		const form = await request.formData();
		const email = String(form.get('email') ?? '').trim().toLowerCase();
		const displayName = String(form.get('display_name') ?? '').trim();
		const role = String(form.get('role') ?? 'desarrollador');

		const values = { emailValue: email, nameValue: displayName, roleValue: role };

		if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
			return fail(400, { ...values, error: 'Escribe un correo válido.' });
		}
		if (displayName.length < 2 || displayName.length > 80) {
			return fail(400, { ...values, error: 'El nombre debe tener entre 2 y 80 caracteres.' });
		}
		if (!ROLES.includes(role as (typeof ROLES)[number])) {
			return fail(400, { ...values, error: 'Elige un rol válido.' });
		}

		const { data, error } = await locals.supabase.rpc('create_team_member', {
			p_email: email,
			p_display_name: displayName,
			p_role: role
		});

		if (error) {
			return fail(400, { ...values, error: friendlyError(error.message) });
		}

		return { success: true, createdName: displayName, emailValue: email, nameValue: '', roleValue: 'desarrollador', createdId: String(data) };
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
