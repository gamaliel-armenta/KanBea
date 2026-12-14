import { error, redirect } from '@sveltejs/kit';
import type { PageServerLoad } from './$types';
import type { DocumentRecord, Profile } from '#lib/types';

export const load: PageServerLoad = async ({ locals, params }) => {
	if (!locals.user) redirect(303, '/login');

	const { data: doc, error: docError } = await locals.supabase
		.from('documents')
		.select('id, code, type, title, body_md, status, owner_id, created_at, updated_at')
		.eq('id', params.id)
		.maybeSingle();

	if (docError) error(500, docError.message);
	if (!doc) error(404, 'Documento no encontrado');

	const { data: owner } = doc.owner_id
		? await locals.supabase
				.from('profiles')
				.select('id, display_name, role')
				.eq('id', doc.owner_id)
				.maybeSingle()
		: { data: null };

	return {
		doc: doc as DocumentRecord,
		ownerName: (owner as Profile | null)?.display_name ?? 'Sin dueño',
		currentUserId: locals.user.id
	};
};
