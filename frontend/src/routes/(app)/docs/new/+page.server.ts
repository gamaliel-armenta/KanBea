import { fail, redirect } from '@sveltejs/kit';
import type { Actions, PageServerLoad } from './$types';
import type { DocumentStatus, DocumentType, Profile } from '#lib/types';

const DOC_TYPES = new Set<DocumentType>(['adr', 'runbook', 'charter', 'decision', 'risk', 'other']);
const DOC_STATUSES = new Set<DocumentStatus>(['draft', 'active']);

export const load: PageServerLoad = async ({ locals }) => {
	if (!locals.user) redirect(303, '/login');
	const { data: profile } = await locals.supabase
		.from('profiles')
		.select('id, display_name, role')
		.eq('id', locals.user.id)
		.maybeSingle();
	if (profile?.role === 'lector') {
		redirect(303, '/docs');
	}
	return { profile: profile as Profile | null };
};

export const actions: Actions = {
	default: async ({ request, locals }) => {
		if (!locals.user) redirect(303, '/login');

		const formData = await request.formData();
		const title = String(formData.get('title') ?? '').trim();
		const type = String(formData.get('type') ?? 'other') as DocumentType;
		const status = String(formData.get('status') ?? 'draft') as DocumentStatus;
		const body = String(formData.get('body_md') ?? '');

		const { data: profile } = await locals.supabase
			.from('profiles')
			.select('role')
			.eq('id', locals.user.id)
			.maybeSingle();

		if (profile?.role === 'patron' || profile?.role === 'lector') {
			return fail(403, { error: 'Tu rol solo puede leer documentación.' });
		}
		if (title.length < 3 || title.length > 200) {
			return fail(400, { error: 'El título debe tener entre 3 y 200 caracteres.', title, type, status, body });
		}
		if (!DOC_TYPES.has(type)) {
			return fail(400, { error: 'Tipo de documento inválido.', title, type, status, body });
		}
		if (!DOC_STATUSES.has(status)) {
			return fail(400, { error: 'Estado inválido.', title, type, status, body });
		}

		const { data, error } = await locals.supabase
			.from('documents')
			.insert({ type, title, body_md: body, status, owner_id: locals.user.id })
			.select('id')
			.single();

		if (error) {
			return fail(500, { error: error.message, title, type, status, body });
		}
		redirect(303, `/docs/${data.id}`);
	}
};
