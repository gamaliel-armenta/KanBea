import { fail, redirect } from '@sveltejs/kit';
import type { Actions, PageServerLoad } from './$types';
import { isModuleName, type ModuleName } from '#lib/project/modules';

const TABLES: Record<ModuleName, string> = {
	requirements: 'requirements',
	risks: 'risks',
	decisions: 'decisions'
};

function text(form: FormData, key: string): string {
	return String(form.get(key) ?? '').trim();
}

function nullable(value: string): string | null {
	return value.length > 0 ? value : null;
}

function payloadFor(module: ModuleName, form: FormData) {
	if (module === 'requirements') {
		return {
			title: text(form, 'title'),
			role: text(form, 'role'),
			need: text(form, 'need'),
			benefit: text(form, 'benefit'),
			acceptance_criteria: text(form, 'acceptance_criteria'),
			priority: text(form, 'priority') || 'media',
			size: text(form, 'size') || 'M',
			status: text(form, 'status') || 'backlog',
			owner_id: nullable(text(form, 'owner_id')),
			task_id: nullable(text(form, 'task_id'))
		};
	}

	if (module === 'risks') {
		return {
			title: text(form, 'title'),
			description: text(form, 'description'),
			probability: Number(text(form, 'probability') || '5'),
			impact: Number(text(form, 'impact') || '5'),
			mitigation: text(form, 'mitigation'),
			contingency: text(form, 'contingency'),
			owner_id: nullable(text(form, 'owner_id')),
			status: text(form, 'status') || 'abierto',
			task_id: nullable(text(form, 'task_id'))
		};
	}

	return {
		title: text(form, 'title'),
		context: text(form, 'context'),
		alternatives: text(form, 'alternatives'),
		decision: text(form, 'decision'),
		justification: text(form, 'justification'),
		consequences: text(form, 'consequences'),
		risks: text(form, 'risks'),
		contingency: text(form, 'contingency'),
		status: text(form, 'status') || 'propuesta',
		decided_at: nullable(text(form, 'decided_at')),
		owner_id: nullable(text(form, 'owner_id')),
		task_id: nullable(text(form, 'task_id'))
	};
}

export const load: PageServerLoad = async ({ locals, params }) => {
	if (!locals.user) redirect(303, '/login');
	if (!isModuleName(params.module)) redirect(303, '/project/requirements');

	const table = TABLES[params.module];
	const [itemsResult, profilesResult, tasksResult] = await Promise.all([
		locals.supabase.from(table).select('*').order('updated_at', { ascending: false }),
		locals.supabase.from('profiles').select('id, display_name, role'),
		locals.supabase.from('tasks').select('id, code, title').is('archived_at', null).order('code')
	]);

	return {
		module: params.module,
		items: itemsResult.data ?? [],
		profiles: profilesResult.data ?? [],
		tasks: tasksResult.data ?? [],
		loadError: itemsResult.error
			? 'No pudimos abrir este módulo en este momento. Vuelve a intentarlo en un momento.'
			: null,
		loadDetail: itemsResult.error?.message ?? null
	};
};

export const actions: Actions = {
	save: async ({ request, locals, params }) => {
		if (!locals.user) redirect(303, '/login');
		if (!isModuleName(params.module)) return fail(404, { error: 'Ese módulo no está disponible.' });

		const form = await request.formData();
		const id = text(form, 'id');
		const module = params.module;
		const payload: Record<string, any> = payloadFor(module, form);

		if (!('title' in payload) || payload.title.length < 3) {
			return fail(400, { error: 'Necesitamos un título de al menos 3 caracteres para reconocerlo.' });
		}

		if (module === 'risks') {
			if (!Number.isFinite(payload.probability) || !Number.isFinite(payload.impact)) {
				return fail(400, { error: 'Probabilidad e impacto necesitan un número entre 0 y 10.' });
			}
			if (!payload.mitigation) {
				return fail(400, { error: 'Cuéntanos cómo lo vas a mitigar; así el riesgo queda accionable.' });
			}
		}

		const table = TABLES[module];
		const result = id
			? await locals.supabase.from(table).update(payload).eq('id', id)
			: await locals.supabase.from(table).insert(payload);

		if (result.error) {
			return fail(400, {
				error: 'No pudimos guardar este registro. Revisa los datos e inténtalo otra vez.',
				detail: result.error.message
			});
		}
		return { success: true, message: id ? 'Listo, guardamos los cambios.' : 'Listo, creamos el registro.' };
	},

	delete: async ({ request, locals, params }) => {
		if (!locals.user) redirect(303, '/login');
		if (!isModuleName(params.module)) return fail(404, { error: 'Ese módulo no está disponible.' });

		const form = await request.formData();
		const id = text(form, 'id');
		if (!id) return fail(400, { error: 'No encontramos el registro que querías eliminar.' });

		const { error } = await locals.supabase.from(TABLES[params.module]).delete().eq('id', id);
		if (error) {
			return fail(400, {
				error: 'No pudimos eliminar el registro. Solo el lead puede hacerlo o quizá ya no existe.',
				detail: error.message
			});
		}
		return { success: true, message: 'Registro eliminado.' };
	}
};
