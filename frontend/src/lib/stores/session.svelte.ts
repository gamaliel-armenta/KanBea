import { apiFetch } from '#lib/api/client';
import { getSupabase } from '#lib/supabase/client';
import type { MeResponse } from '#lib/types';

class SessionStore {
	profile = $state<MeResponse | null>(null);
	loading = $state(false);
	error = $state<string | null>(null);

	async loadProfile(force = false): Promise<void> {
		if (this.loading) return;
		if (this.profile && !force) return;

		this.loading = true;
		this.error = null;

		try {
			this.profile = await apiFetch<MeResponse>('/api/me');
		} catch {
			// Si el API está dormido (Render free) o no corre en local, el perfil
			// sigue siendo legible por RLS. El tablero no debe romperse por eso.
			const supabase = getSupabase();
			const {
				data: { user }
			} = await supabase.auth.getUser();

			if (!user) {
				this.error = 'Tu sesión no es válida. Vuelve a entrar.';
				return;
			}

			const { data, error } = await supabase
				.from('profiles')
				.select('id, display_name, role')
				.eq('id', user.id)
				.maybeSingle();

			if (error || !data) {
				this.error = 'No pudimos cargar tu perfil. Reintenta en un momento.';
			} else {
				this.profile = {
					id: String(data.id),
					displayName: String(data.display_name),
					role: data.role as MeResponse['role'],
					email: user.email ?? null
				};
			}
		} finally {
			this.loading = false;
		}
	}

	async signOut(): Promise<void> {
		await getSupabase().auth.signOut();
		window.location.assign('/login');
	}
}

export const session = new SessionStore();
