import { redirect } from '@sveltejs/kit';
import type { RequestHandler } from './$types';

type OtpType = 'email' | 'magiclink' | 'recovery' | 'invite' | 'email_change';

export const GET: RequestHandler = async ({ url, locals }) => {
	const code = url.searchParams.get('code');
	const tokenHash = url.searchParams.get('token_hash');
	const type = url.searchParams.get('type');

	const nextParam = url.searchParams.get('next') ?? '/board';
	const next =
		nextParam.startsWith('/') && !nextParam.startsWith('//') && !nextParam.startsWith('/\\')
			? nextParam
			: '/board';

	if (code) {
		const { error } = await locals.supabase.auth.exchangeCodeForSession(code);
		if (error) {
			console.error('No pudimos validar el enlace (code):', error.message);
			throw redirect(303, '/login?error=callback');
		}
	} else if (tokenHash && type) {
		const { error } = await locals.supabase.auth.verifyOtp({
			token_hash: tokenHash,
			type: type as OtpType
		});
		if (error) {
			console.error('No pudimos validar el enlace (token_hash):', error.message);
			throw redirect(303, '/login?error=callback');
		}
	} else {
		throw redirect(303, '/login?error=callback');
	}

	throw redirect(303, next);
};
