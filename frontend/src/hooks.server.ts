import { createServerClient } from '@supabase/ssr';
import type { Handle } from '@sveltejs/kit/hooks';
import { PUBLIC_SUPABASE_PUBLISHABLE_KEY, PUBLIC_SUPABASE_URL } from '$app/env/public';

export const handle: Handle = async ({ event, resolve }) => {
	event.locals.supabase = createServerClient(PUBLIC_SUPABASE_URL, PUBLIC_SUPABASE_PUBLISHABLE_KEY, {
		cookies: {
			getAll: () => event.cookies.getAll(),
			setAll: (cookiesToSet) => {
				for (const { name, value, options } of cookiesToSet) {
					event.cookies.set(name, value, { ...options, path: '/' });
				}
			}
		}
	});

	// Los assets no necesitan validar sesión contra Supabase.
	const isAsset =
		event.url.pathname.startsWith('/_app/') || event.url.pathname === '/favicon.svg';

	if (isAsset) {
		return resolve(event);
	}

	const {
		data: { user }
	} = await event.locals.supabase.auth.getUser();

	event.locals.user = user;
	return resolve(event);
};
