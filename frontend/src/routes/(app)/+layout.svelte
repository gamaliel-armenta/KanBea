<script lang="ts">
	import Navbar from '#lib/components/Navbar.svelte';
	import Mascot from '#lib/components/Mascot.svelte';
	import { session } from '#lib/stores/session.svelte';
	import { onMount } from 'svelte';
	import type { LayoutProps } from './$types';

	let { data, children }: LayoutProps = $props();

	onMount(() => {
		void session.loadProfile();
	});

	const profileName = $derived(session.profile?.displayName ?? data.user.email ?? 'Equipo');
	const role = $derived(session.profile?.role ?? null);
</script>

<div class="min-h-dvh">
	<Navbar {profileName} {role} pathname={data.pathname} />

	{#if session.error}
		<div class="mx-auto max-w-[110rem] px-4 pt-4 sm:px-6 lg:px-8">
			<div class="alert alert-warning items-start gap-3 border-warning/30 bg-warning/10 text-base-content shadow-sm">
				<Mascot size={42} mood="thinking" />
				<div>
					<p class="font-semibold text-base-content">No pudimos cargar tu perfil</p>
					<p class="mt-1 text-sm text-base-content/70">{session.error}</p>
				</div>
				<button
					type="button"
					class="btn btn-warning btn-sm ml-auto"
					onclick={() => void session.loadProfile(true)}
				>
					Reintentar
				</button>
			</div>
		</div>
	{/if}

	<main id="contenido" class="mx-auto w-full max-w-[110rem] p-4 sm:p-6 lg:p-8">
		{@render children()}
	</main>
</div>
