import { fail, redirect } from '@sveltejs/kit';
import type { Actions, PageServerLoad } from './$types';
import type { Feedback, Profile, Role } from '#lib/types';

function text(value: FormDataEntryValue | null): string {
	return String(value ?? '').trim();
}

export const load: PageServerLoad = async ({ locals }) => {
	if (!locals.user) redirect(303, '/login');

	const profilesResult = await locals.supabase
		.from('profiles')
		.select('id, display_name, role')
		.order('display_name', { ascending: true });

	const profiles = (profilesResult.data ?? []) as Profile[];
	const me = profiles.find((profile) => profile.id === locals.user?.id);
	const role: Role = me?.role ?? 'desarrollador';
	if (role === 'patron') redirect(303, '/board');

	const [receivedResult, sentResult] = await Promise.all([
		locals.supabase
			.from('feedback')
			.select('id, from_id, to_id, situation, behavior, impact, date, private, created_at')
			.eq('to_id', locals.user.id)
			.order('date', { ascending: false }),
		locals.supabase
			.from('feedback')
			.select('id, from_id, to_id, situation, behavior, impact, date, private, created_at')
			.eq('from_id', locals.user.id)
			.order('date', { ascending: false })
	]);

	const nameById = new Map(profiles.map((profile) => [profile.id, profile.display_name]));
	const decorate = (rows: Feedback[]) =>
		rows.map((row) => ({
			...row,
			from_name: nameById.get(row.from_id) ?? 'Alguien del equipo',
			to_name: nameById.get(row.to_id) ?? 'Alguien del equipo'
		}));

	return {
		role,
		profiles,
		received: decorate((receivedResult.data ?? []) as Feedback[]),
		sent: decorate((sentResult.data ?? []) as Feedback[]),
		loadError: receivedResult.error?.message ?? sentResult.error?.message ?? null
	};
};

export const actions: Actions = {
	create: async ({ request, locals }) => {
		if (!locals.user) redirect(303, '/login');

		const form = await request.formData();
		const toId = text(form.get('to_id'));
		const situation = text(form.get('situation'));
		const behavior = text(form.get('behavior'));
		const impact = text(form.get('impact'));

		if (!toId) return fail(400, { error: 'Elige a quién va dirigido.' });
		if (toId === locals.user.id) return fail(400, { error: 'No puedes enviarte feedback a ti.' });
		if (situation.length < 3 || behavior.length < 3 || impact.length < 3) {
			return fail(400, { error: 'Describe situación, conducta e impacto con al menos 3 caracteres.' });
		}
		if (situation.length > 2000 || behavior.length > 2000 || impact.length > 2000) {
			return fail(400, { error: 'Cada campo admite hasta 2000 caracteres.' });
		}

		const { error } = await locals.supabase.from('feedback').insert({
			to_id: toId,
			situation,
			behavior,
			impact,
			private: true
		});

		if (error) return fail(400, { error: error.message });
		return { success: true };
	}
};
