import { redirect } from '@sveltejs/kit';
import type { PageServerLoad } from './$types';
import type { DocumentRecord, Profile } from '#lib/types';

export const load: PageServerLoad = async ({ locals }) => {
	if (!locals.user) redirect(303, '/login');

	const [docsResult, profilesResult] = await Promise.all([
		locals.supabase
			.from('documents')
			.select('id, code, type, title, body_md, status, owner_id, created_at, updated_at')
			.order('updated_at', { ascending: false }),
		locals.supabase.from('profiles').select('id, display_name, role')
	]);

	const profiles = (profilesResult.data ?? []) as Profile[];
	const nameById = new Map(profiles.map((profile) => [profile.id, profile.display_name]));

	return {
		documents: ((docsResult.data ?? []) as DocumentRecord[]).map((doc) => ({
			...doc,
			owner_name: doc.owner_id ? (nameById.get(doc.owner_id) ?? 'Sin dueño') : 'Sin dueño'
		})),
		loadError: docsResult.error?.message ?? profilesResult.error?.message ?? null
	};
};
