import { error, redirect } from '@sveltejs/kit';
import type { PageServerLoad } from './$types';
import type { Profile, Review } from '#lib/types';

export const load: PageServerLoad = async ({ locals, params }) => {
	if (!locals.user) redirect(303, '/login');

	const { data: review, error: reviewError } = await locals.supabase
		.from('reviews')
		.select(
			'id, code, task_id, artifact_name, review_type, complexity, pr_url, requested_by, reviewer_id, status, result, requested_at, completed_at, checklist, notes'
		)
		.eq('id', params.id)
		.maybeSingle();

	if (reviewError) error(500, reviewError.message);
	if (!review) error(404, 'Revisión no encontrada');

	const [profilesResult, taskResult] = await Promise.all([
		locals.supabase.from('profiles').select('id, display_name, role'),
		review.task_id
			? locals.supabase.from('tasks').select('id, code, title').eq('id', review.task_id).maybeSingle()
			: Promise.resolve({ data: null, error: null })
	]);

	const profiles = (profilesResult.data ?? []) as Profile[];
	const reviewer = profiles.find((profile) => profile.id === (review as Review).reviewer_id);
	const requester = profiles.find((profile) => profile.id === (review as Review).requested_by);

	return {
		review: review as Review,
		reviewerName: reviewer?.display_name ?? 'Sin revisor',
		requesterName: requester?.display_name ?? 'Sin solicitante',
		task: (taskResult.data ?? null) as { id: string; code: string; title: string } | null,
		currentUserId: locals.user.id
	};
};
