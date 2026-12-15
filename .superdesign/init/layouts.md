# Layouts y shells

App shell de FlowDesk: raíz delgada + layout autenticado con Navbar, error de perfil, mascota y `<main>`. La página de login es una pantalla pública de dos paneles. El layout raíz solo importa `app.css`.

## src/routes/+layout.svelte

```svelte
<script lang="ts">
	import '../app.css';
	import type { LayoutProps } from './$types';

	let { children }: LayoutProps = $props();
</script>

{@render children()}

```

## src/routes/(app)/+layout.svelte

```svelte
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
					<p class="font-semibold text-warning">No pudimos cargar tu perfil</p>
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

```

## src/routes/(app)/+layout.server.ts

```ts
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

```

## src/routes/login/+page.svelte

```svelte
<script lang="ts">
	import Mascot from '#lib/components/Mascot.svelte';
	type LoginForm = {
		success?: boolean;
		email?: string;
		error?: string;
		passwordMode?: boolean;
	};

	let {
		data,
		form
	}: {
		data: { callbackError: boolean; passwordLoginEnabled: boolean };
		form: LoginForm | null;
	} = $props();

	let showPassword = $state(false);

	$effect(() => {
		if (form?.passwordMode) {
			showPassword = true;
		}
	});
</script>

<svelte:head>
	<title>Entrar · FlowDesk</title>
</svelte:head>

<main class="relative grid min-h-dvh place-items-center overflow-hidden px-4 py-8 sm:p-6 lg:p-10">
	<div
		class="pointer-events-none absolute -left-32 top-1/4 h-96 w-96 rounded-full bg-primary/10 blur-3xl"
		aria-hidden="true"
	></div>
	<div
		class="pointer-events-none absolute -right-32 bottom-0 h-96 w-96 rounded-full bg-secondary/10 blur-3xl"
		aria-hidden="true"
	></div>

	<div
		class="relative grid w-full max-w-5xl animate-rise overflow-hidden rounded-[2rem] border border-base-300 bg-base-100 shadow-2xl shadow-primary/10 lg:grid-cols-[1.05fr_1fr]"
	>
		<section
			class="relative hidden flex-col justify-between overflow-hidden bg-neutral p-10 text-neutral-content lg:flex"
		>
			<div
				class="pointer-events-none absolute -right-24 -top-24 h-72 w-72 rounded-full border border-white/10 bg-secondary/30 blur-2xl"
				aria-hidden="true"
			></div>
			<div
				class="pointer-events-none absolute -bottom-32 -left-24 h-80 w-80 rounded-full bg-primary/60 blur-3xl"
				aria-hidden="true"
			></div>

			<div class="relative">
				<div class="flex items-center gap-3">
					<div
						class="grid h-12 w-12 place-items-center rounded-2xl bg-primary font-display text-2xl font-semibold text-primary-content shadow-lg shadow-primary/40 ring-1 ring-white/10"
					>
						F
					</div>
					<div>
						<p class="font-display text-2xl leading-none tracking-tight">FlowDesk</p>
						<p class="mt-1 text-[11px] uppercase tracking-[0.2em] text-neutral-content/50">
							Equipo de dos
						</p>
					</div>
				</div>

				<h1 class="mt-12 max-w-sm text-balance font-display text-4xl leading-[1.08] tracking-tight">
					Claridad para avanzar, sin vigilancia.
				</h1>
				<Mascot size={86} mood="happy" class="mt-6 text-neutral-content" />
				<p class="mt-4 max-w-sm text-sm leading-relaxed text-neutral-content/65">
					Un tablero que muestra el flujo, protege el foco y deja por escrito los acuerdos del
					equipo.
				</p>
			</div>

			<ul class="relative mt-10 space-y-3 text-sm text-neutral-content/75 stagger">
				<li class="flex items-start gap-3">
					<span
						class="mt-0.5 grid h-6 w-6 shrink-0 place-items-center rounded-full border border-white/15 bg-white/5 text-[11px] font-semibold text-neutral-content/70"
					>
						1
					</span>
					<span>WIP pequeño: una cosa a la vez por persona.</span>
				</li>
				<li class="flex items-start gap-3">
					<span
						class="mt-0.5 grid h-6 w-6 shrink-0 place-items-center rounded-full border border-white/15 bg-white/5 text-[11px] font-semibold text-neutral-content/70"
					>
						2
					</span>
					<span>Bloqueos con motivo y edad visible.</span>
				</li>
				<li class="flex items-start gap-3">
					<span
						class="mt-0.5 grid h-6 w-6 shrink-0 place-items-center rounded-full border border-white/15 bg-white/5 text-[11px] font-semibold text-neutral-content/70"
					>
						3
					</span>
					<span>Evidencia y acuerdos antes que reportes de horas.</span>
				</li>
			</ul>

			<p class="relative text-[11px] leading-relaxed text-neutral-content/55">
				Scrumban interno · sin cronómetros ni vigilancia de conexión.
			</p>
		</section>

		<section class="p-6 sm:p-10 lg:p-12">
			<div class="mb-8 flex items-center gap-3 lg:hidden">
				<div
					class="grid h-10 w-10 place-items-center rounded-xl bg-primary font-display text-lg font-semibold text-primary-content"
				>
					F
				</div>
				<div>
					<p class="font-display text-lg leading-none">FlowDesk</p>
					<p class="mt-1 text-[10px] uppercase tracking-[0.18em] text-base-content/60">
						Scrumban interno
					</p>
				</div>
			</div>

			<p class="text-[11px] font-semibold uppercase tracking-[0.18em] text-accent">
				Acceso del equipo
			</p>
			<h2 class="mt-2 font-display text-3xl tracking-tight text-base-content">
				{showPassword ? 'Entrar con contraseña' : 'Entrar al tablero'}
			</h2>
			<p class="mt-2 text-sm leading-relaxed text-base-content/60">
				{showPassword
					? 'Disponible solo en desarrollo. En producción se usa el enlace de un solo uso.'
					: 'Te enviamos un enlace de un solo uso. Sin contraseñas que recordar.'}
			</p>

			{#if data.callbackError}
				<div role="alert" class="alert alert-warning mt-6 items-start text-sm">
					<span>
						El enlace no se pudo validar. Pide uno nuevo desde este mismo navegador y ábrelo aquí;
						no uses el enlace generado desde el dashboard.
					</span>
				</div>
			{/if}

			<div class="mt-6">
				{#if form?.success}
					<div role="status" class="animate-scale rounded-2xl border border-success/20 bg-success/5 p-5">
						<div
							class="grid h-10 w-10 place-items-center rounded-full bg-success text-sm font-bold text-success-content"
						>
							✓
						</div>
						<h3 class="mt-3 font-display text-xl text-base-content">Revisa tu correo</h3>
						<p class="mt-2 text-sm leading-relaxed text-base-content/65">
							Enviamos un enlace de acceso a <strong>{form.email}</strong>. Caduca pronto y solo
							sirve una vez.
						</p>
						<p class="mt-2 text-xs leading-relaxed text-base-content/60">
							Si no llega en 2 minutos, revisa spam o pide que te inviten de nuevo.
						</p>
					</div>
				{:else if showPassword}
					<form method="POST" action="?/password" class="space-y-4">
						<div
							class="badge badge-warning badge-outline w-full justify-center gap-1 py-3 text-[11px] font-semibold uppercase tracking-[0.14em]"
						>
							Solo desarrollo
						</div>

						<label class="block w-full">
							<span class="mb-1 block text-sm font-medium text-base-content/80">Correo</span>
							<input
								name="email"
								type="email"
								required
								autocomplete="email"
								inputmode="email"
								spellcheck="false"
								value={form?.email ?? ''}
								class="input input-bordered w-full bg-base-100"
								placeholder="tu@equipo.com"
							/>
						</label>

						<label class="block w-full">
							<span class="mb-1 block text-sm font-medium text-base-content/80">Contraseña</span>
							<input
								name="password"
								type="password"
								required
								autocomplete="current-password"
								class="input input-bordered w-full bg-base-100"
								placeholder="••••••••"
							/>
						</label>

						{#if form?.error}
							<div role="alert" class="alert alert-warning text-sm">
								<span>{form.error}</span>
							</div>
						{/if}

						<button type="submit" class="btn btn-primary w-full">Entrar</button>

						<button
							type="button"
							onclick={() => (showPassword = false)}
							class="btn btn-ghost btn-sm w-full text-base-content/60"
						>
							Volver al enlace de correo
						</button>
					</form>
				{:else}
					<form method="POST" action="?/magic" class="space-y-4">
						<label class="block w-full">
							<span class="mb-1 block text-sm font-medium text-base-content/80">Correo</span>
							<input
								name="email"
								type="email"
								required
								autocomplete="email"
								inputmode="email"
								spellcheck="false"
								value={form?.email ?? ''}
								class="input input-bordered w-full bg-base-100"
								placeholder="tu@equipo.com"
								aria-describedby={form?.error ? 'email-error' : undefined}
							/>
						</label>

						{#if form?.error}
							<div id="email-error" role="alert" class="alert alert-warning text-sm">
								<span>{form.error}</span>
							</div>
						{/if}

						<button type="submit" class="btn btn-primary w-full">Enviar enlace</button>
					</form>

					{#if data.passwordLoginEnabled}
						<div class="divider my-4 text-[11px] uppercase tracking-[0.16em] text-base-content/35">
							o
						</div>
						<button
							type="button"
							onclick={() => (showPassword = true)}
							class="btn btn-outline btn-secondary w-full"
						>
							Usar contraseña (solo desarrollo)
						</button>
					{/if}
				{/if}
			</div>

			<p class="mt-8 text-xs leading-relaxed text-base-content/60">
				El acceso está limitado a las cuentas del equipo. Si no tienes cuenta, pide que te inviten
				desde Supabase.
			</p>
		</section>
	</div>
</main>

```

