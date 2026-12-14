import { PUBLIC_API_URL } from '$app/env/public';
import { getSupabase } from '#lib/supabase/client';

export class ApiError extends Error {
	constructor(
		readonly status: number,
		message: string
	) {
		super(message);
		this.name = 'ApiError';
	}
}

/**
 * Llama al backend C# con el access token de Supabase.
 * El backend valida la firma y el rol del equipo.
 */
export async function apiFetch<T>(path: string, init: RequestInit = {}): Promise<T> {
	if (!PUBLIC_API_URL) {
		throw new Error('Falta PUBLIC_API_URL en la configuración del frontend.');
	}

	const {
		data: { session },
		error
	} = await getSupabase().auth.getSession();

	if (error || !session) {
		throw new ApiError(401, 'No hay una sesión activa. Vuelve a entrar.');
	}

	const headers = new Headers(init.headers);
	headers.set('Authorization', `Bearer ${session.access_token}`);
	if (init.body && !headers.has('Content-Type')) {
		headers.set('Content-Type', 'application/json');
	}

	const base = PUBLIC_API_URL.replace(/\/$/, '');
	const response = await fetch(`${base}${path}`, { ...init, headers });

	if (!response.ok) {
		let detail = `El API respondió con ${response.status}.`;

		try {
			const body: unknown = await response.json();
			if (body && typeof body === 'object') {
				const candidate = body as { detail?: unknown; title?: unknown };
				if (typeof candidate.detail === 'string') detail = candidate.detail;
				else if (typeof candidate.title === 'string') detail = candidate.title;
			}
		} catch {
			// El cuerpo no era JSON; se conserva el mensaje genérico.
		}

		throw new ApiError(response.status, detail);
	}

	if (response.status === 204) {
		return undefined as T;
	}

	return (await response.json()) as T;
}
