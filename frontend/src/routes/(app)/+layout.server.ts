import { redirect } from '@sveltejs/kit';
import type { LayoutServerLoad } from './$types';

export const load: LayoutServerLoad = async ({ locals, url }) => {
	if (!locals.user) {
		throw redirect(303, '/login');
	}

	return {
		pathname: url.pathname,
		user: {
			id: locals.user.id,
			email: locals.user.email ?? null
		}
	};
};
