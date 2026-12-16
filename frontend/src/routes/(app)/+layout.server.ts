import { redirect } from '@sveltejs/kit';
import type { LayoutServerLoad } from './$types';

export const load: LayoutServerLoad = async ({ locals, url }) => {
	if (!locals.user) {
		throw redirect(303, '/login');
	}

	if (url.pathname !== '/docs' && url.pathname !== '/docs/new' && !url.pathname.startsWith('/docs/')) {
		const { data: profile } = await locals.supabase
			.from('profiles')
			.select('role')
			.eq('id', locals.user.id)
			.maybeSingle();

		if (profile?.role === 'lector') {
			throw redirect(303, '/docs');
		}
	}

	return {
		pathname: url.pathname,
		user: {
			id: locals.user.id,
			email: locals.user.email ?? null
		}
	};
};
