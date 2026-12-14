import { createBrowserClient } from '@supabase/ssr';
import type { SupabaseClient } from '@supabase/supabase-js';
import { PUBLIC_SUPABASE_PUBLISHABLE_KEY, PUBLIC_SUPABASE_URL } from '$app/env/public';

let client: SupabaseClient | null = null;

/**
 * Cliente de navegador. Se crea de forma perezosa para no tocar
 * document.cookie durante el SSR.
 */
export function getSupabase(): SupabaseClient {
	if (typeof window === 'undefined') {
		throw new Error('getSupabase() solo está disponible en el navegador.');
	}

	client ??= createBrowserClient(PUBLIC_SUPABASE_URL, PUBLIC_SUPABASE_PUBLISHABLE_KEY);
	return client;
}
