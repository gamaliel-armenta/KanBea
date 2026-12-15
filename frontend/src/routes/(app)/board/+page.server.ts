import type { PageServerLoad } from './$types';
import type { Profile, Task } from '#lib/types';

const TASK_COLUMNS =
	'id, code, title, description, status, owner_id, kind, size, due_date, started_at, blocked_reason, blocked_since, pr_url, evidence, pending, created_at, moved_at, done_at, archived_at';

export const load: PageServerLoad = async ({ locals }) => {
	const [tasksResult, profilesResult, charterResult] = await Promise.all([
		locals.supabase
			.from('tasks')
			.select(TASK_COLUMNS)
			.is('archived_at', null)
			.order('moved_at', { ascending: true }),
		locals.supabase
			.from('profiles')
			.select('id, display_name, role')
			.order('display_name', { ascending: true }),
		locals.supabase
			.from('documents')
			.select('id, title, body_md, updated_at')
			.eq('type', 'charter')
			.eq('status', 'active')
			.order('updated_at', { ascending: false })
			.limit(1)
	]);

	const tasks = (tasksResult.data ?? []) as Task[];
	const profiles = (profilesResult.data ?? []) as Profile[];
	const charter = charterResult.data?.[0] ?? null;
	const loadError =
		tasksResult.error?.message ?? profilesResult.error?.message ?? charterResult.error?.message ?? null;

	return {
		tasks,
		profiles,
		charter,
		loadError
	};
};
