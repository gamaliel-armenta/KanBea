import { dev } from '$app/env';
import { DEV_PASSWORD_LOGIN } from '$app/env/private';
import { fail, redirect } from '@sveltejs/kit';
import type { Actions, PageServerLoad } from './$types';

const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function passwordLoginEnabled(): boolean {
	// Doble candado: la bandera y el modo dev. Un build de producción nunca lo habilita.
	return dev && DEV_PASSWORD_LOGIN;
}

export const load: PageServerLoad = async ({ locals, url }) => {
	if (locals.user) {
		throw redirect(303, '/board');
	}

	return {
		callbackError: url.searchParams.get('error') === 'callback',
		passwordLoginEnabled: passwordLoginEnabled()
	};
};

export const actions: Actions = {
	magic: async ({ request, url, locals }) => {
		const form = await request.formData();
		const email = String(form.get('email') ?? '').trim().toLowerCase();

		if (email.length > 254 || !emailPattern.test(email)) {
			return fail(400, { email, error: 'Escribe un correo válido.' });
		}

		const { error } = await locals.supabase.auth.signInWithOtp({
			email,
			options: {
				emailRedirectTo: `${url.origin}/auth/callback`,
				// Solo las cuentas ya invitadas pueden entrar.
				shouldCreateUser: false
			}
		});

		if (error) {
			console.error('No pudimos enviar el enlace de acceso:', error.message);

			const detail = error.message.toLowerCase();
			if (detail.includes('rate limit') || detail.includes('security purposes')) {
				return fail(429, {
					email,
					error: 'Espera al menos un minuto antes de pedir otro enlace (límite de Supabase).'
				});
			}
			if (detail.includes('email address') || detail.includes('invalid email')) {
				return fail(400, {
					email,
					error: 'Supabase rechaza ese correo. Usa un dominio real, no .local.'
				});
			}
			if (detail.includes('redirect')) {
				return fail(500, {
					email,
					error:
						'La URL de redirección no está permitida en Supabase. Revisa Site URL y Redirect URLs.'
				});
			}

			return fail(500, {
				email,
				error:
					'No pudimos enviar el enlace. Intenta de nuevo en unos minutos; si sigue igual, pide que te inviten.'
			});
		}

		return { success: true, email };
	},

	password: async ({ request, locals }) => {
		if (!passwordLoginEnabled()) {
			return fail(404, {
				passwordMode: true,
				error: 'El acceso por contraseña está deshabilitado.'
			});
		}

		const form = await request.formData();
		const email = String(form.get('email') ?? '').trim().toLowerCase();
		const password = String(form.get('password') ?? '');

		if (email.length > 254 || !emailPattern.test(email)) {
			return fail(400, {
				email,
				passwordMode: true,
				error: 'Escribe un correo válido.'
			});
		}

		if (password.length === 0) {
			return fail(400, {
				email,
				passwordMode: true,
				error: 'Escribe la contraseña.'
			});
		}

		const { error } = await locals.supabase.auth.signInWithPassword({ email, password });

		if (error) {
			console.error('No pudimos iniciar sesión con contraseña:', error.message);

			const detail = error.message.toLowerCase();
			if (detail.includes('not confirmed')) {
				return fail(400, {
					email,
					passwordMode: true,
					error: 'El correo no está confirmado. Confírmalo en Supabase y vuelve a intentar.'
				});
			}
			if (detail.includes('disabled')) {
				return fail(400, {
					email,
					passwordMode: true,
					error: 'El proveedor de email/contraseña está deshabilitado en Supabase.'
				});
			}

			// No revelar si el correo existe.
			return fail(400, {
				email,
				passwordMode: true,
				error: 'Correo o contraseña incorrectos.'
			});
		}

		throw redirect(303, '/board');
	}
};
