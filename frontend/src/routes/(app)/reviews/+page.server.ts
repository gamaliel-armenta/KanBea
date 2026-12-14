import type { PageServerLoad } from './$types';
import type { Profile, Review } from '#lib/types';

const REVIEW_COLUMNS =
	'id, code, task_id, artifact_name, review_type, complexity, pr_url, requested_by, reviewer_id, status, result, requested_at, completed_at, checklist, notes';

export const load: PageServerLoad = async ({ locals }) => {
	const [reviewsResult, profilesResult, tasksResult] = await Promise.all([
		locals.supabase
			.from('reviews')
			.select(REVIEW_COLUMNS)
			.order('requested_at', { ascending: false }),
		locals.supabase.from('profiles').select('id, display_name, role'),
		locals.supabase.from('tasks').select('id, code, title').is('archived_at', null)
	]);

	const reviews = (reviewsResult.data ?? []) as Review[];
	const profiles = (profilesResult.data ?? []) as Profile[];
	const tasks = (tasksResult.data ?? []) as { id: string; code: string; title: string }[];
	const profileName = new Map(profiles.map((profile) => [profile.id, profile.display_name]));
	const taskMeta = new Map(tasks.map((task) => [task.id, task]));

	return {
		reviews: reviews.map((review) => ({
			...review,
			reviewer_name: profileName.get(review.reviewer_id) ?? 'Sin revisor',
			requester_name: profileName.get(review.requested_by) ?? 'Sin solicitante',
			task_code: review.task_id ? (taskMeta.get(review.task_id)?.code ?? null) : null,
			task_title: review.task_id ? (taskMeta.get(review.task_id)?.title ?? null) : null
		})),
		profiles,
		loadError:
			reviewsResult.error?.message ?? profilesResult.error?.message ?? tasksResult.error?.message ?? null
	};
};
