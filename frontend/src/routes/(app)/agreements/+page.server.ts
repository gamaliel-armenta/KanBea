import { fail, redirect } from '@sveltejs/kit';
import type { Actions, PageServerLoad } from './$types';
import type { Agreement, AgreementCategory } from '#lib/types';

const CATEGORIES: AgreementCategory[] = ['wip', 'dod', 'review_sla', 'publicacion', 'otro'];

function category(value: FormDataEntryValue | null): AgreementCategory {
	const candidate = String(value ?? '') as AgreementCategory;
	return CATEGORIES.includes(candidate) ? candidate : 'otro';
}

function text(value: FormDataEntryValue | null): string {
	return String(value ?? '').trim();
}

export const load: PageServerLoad = async ({ locals }) => {
	if (!locals.user) redirect(303, '/login');

	const result = await locals.supabase
		.from('agreements')
		.select('id, text, category, pinned, created_by, created_at, archived_at')
		.is('archived_at', null)
		.order('pinned', { ascending: false })
		.order('created_at', { ascending: false });

	return {
		agreements: (result.data ?? []) as Agreement[],
		loadError: result.error?.message ?? null
	};
};

export const actions: Actions = {
	create: async ({ request, locals }) => {
		if (!locals.user) redirect(303, '/login');

		const form = await request.formData();
		const body = text(form.get('text'));
		if (body.length < 3 || body.length > 500) {
			return fail(400, { error: 'El acuerdo debe tener entre 3 y 500 caracteres.' });
		}

		const { error } = await locals.supabase.from('agreements').insert({
			text: body,
			category: category(form.get('category')),
			pinned: form.get('pinned') === 'on'
		});

		if (error) return fail(400, { error: error.message });
		return { success: true };
	},

	update: async ({ request, locals }) => {
		if (!locals.user) redirect(303, '/login');

		const form = await request.formData();
		const id = text(form.get('id'));
		const body = text(form.get('text'));
		if (!id) return fail(400, { error: 'Falta el identificador del acuerdo.' });
		if (body.length < 3 || body.length > 500) {
			return fail(400, { error: 'El acuerdo debe tener entre 3 y 500 caracteres.' });
		}

		const { error } = await locals.supabase
			.from('agreements')
			.update({
				text: body,
				category: category(form.get('category')),
				pinned: form.get('pinned') === 'on'
			})
			.eq('id', id);

		if (error) return fail(400, { error: error.message });
		return { success: true };
	},

	archive: async ({ request, locals }) => {
		if (!locals.user) redirect(303, '/login');

		const form = await request.formData();
		const id = text(form.get('id'));
		if (!id) return fail(400, { error: 'Falta el identificador del acuerdo.' });

		const { error } = await locals.supabase
			.from('agreements')
			.update({ archived_at: new Date().toISOString() })
			.eq('id', id);

		if (error) return fail(400, { error: error.message });
		return { success: true };
	}
};
