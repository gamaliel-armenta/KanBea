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
	<title>Entrar · KanBea</title>
</svelte:head>

<main class="grid min-h-dvh place-items-center bg-base-200 px-4 py-8 sm:p-6 lg:p-10">
	<div class="grid w-full max-w-4xl animate-rise overflow-hidden rounded border border-base-300 bg-base-100 lg:grid-cols-[0.9fr_1.1fr]">
		<section class="hidden flex-col justify-between gap-10 border-r border-base-300 bg-primary p-8 text-primary-content lg:flex">
			<div>
				<p class="font-display text-2xl tracking-tight">KanBea</p>
				<p class="mt-1 text-[11px] uppercase tracking-[0.16em] text-primary-content/65">
					Control de solicitudes y cambios
				</p>

				<h1 class="mt-8 max-w-xs text-balance font-display text-4xl leading-[1.08] tracking-tight">
					Claridad para avanzar, sin vigilancia.
				</h1>
				<Mascot size={72} mood="happy" class="mt-5 text-neutral-content" />
				<p class="mt-4 max-w-sm text-sm leading-relaxed text-primary-content/80">
					Un solo lugar para el tablero, las revisiones, la documentación y los acuerdos del
					equipo.
				</p>
			</div>

			<ul class="space-y-3 text-sm text-primary-content/85 stagger">
				<li class="flex items-start gap-3">
					<span class="mt-0.5 grid h-5 w-5 shrink-0 place-items-center rounded border border-primary-content/25 text-[10px] font-semibold">
						1
					</span>
					<span>WIP pequeño: una cosa a la vez por persona.</span>
				</li>
				<li class="flex items-start gap-3">
					<span class="mt-0.5 grid h-5 w-5 shrink-0 place-items-center rounded border border-primary-content/25 text-[10px] font-semibold">
						2
					</span>
					<span>Bloqueos con motivo y edad visible.</span>
				</li>
				<li class="flex items-start gap-3">
					<span class="mt-0.5 grid h-5 w-5 shrink-0 place-items-center rounded border border-primary-content/25 text-[10px] font-semibold">
						3
					</span>
					<span>Evidencia y acuerdos antes que reportes de horas.</span>
				</li>
			</ul>
		</section>

		<section class="p-6 sm:p-10 lg:p-12">
			<p class="mb-8 font-display text-xl tracking-tight text-base-content lg:hidden">KanBea</p>

			<p class="text-[11px] font-semibold uppercase tracking-[0.16em] text-primary">
				Acceso del equipo
			</p>
			<h2 class="mt-2 font-display text-3xl tracking-tight text-base-content">
				{showPassword ? 'Entrar con contraseña' : 'Entrar al tablero'}
			</h2>
			<p class="mt-2 text-sm leading-relaxed text-base-content/70">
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
					<div role="status" class="animate-scale rounded border border-success/30 bg-success/5 p-5">
						<div
							class="grid h-9 w-9 place-items-center rounded border border-success/30 bg-success/10 text-sm font-bold text-success"
						>
							✓
						</div>
						<h3 class="mt-3 font-display text-xl text-base-content">Revisa tu correo</h3>
						<p class="mt-2 text-sm leading-relaxed text-base-content/70">
							Enviamos un enlace de acceso a <strong>{form.email}</strong>. Caduca pronto y solo
							sirve una vez.
						</p>
						<p class="mt-2 text-xs leading-relaxed text-base-content/70">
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
							class="btn btn-ghost btn-sm w-full text-base-content/70"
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
						<div class="divider my-4 text-[11px] uppercase tracking-[0.16em] text-base-content/70">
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

			<p class="mt-8 text-xs leading-relaxed text-base-content/70">
				El acceso está limitado a las cuentas del equipo. Si no tienes cuenta, pide que te inviten
				desde Supabase.
			</p>
		</section>
	</div>
</main>
