import { redirect } from '@sveltejs/kit';
import type { PageServerLoad } from './$types';
import type { Profile } from '#lib/types';

export const load: PageServerLoad = async ({ locals }) => {
	if (!locals.user) redirect(303, '/login');

	const [profilesResult, tasksResult] = await Promise.all([
		locals.supabase.from('profiles').select('id, display_name, role').order('display_name'),
		locals.supabase
			.from('tasks')
			.select('id, code, title')
			.is('archived_at', null)
			.neq('status', 'done')
			.order('code')
	]);

	return {
		profiles: (profilesResult.data ?? []) as Profile[],
		tasks: (tasksResult.data ?? []) as { id: string; code: string; title: string }[],
		currentUserId: locals.user.id,
		loadError: profilesResult.error?.message ?? tasksResult.error?.message ?? null
	};
};
