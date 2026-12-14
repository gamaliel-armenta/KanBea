<script lang="ts">
	import { ArchiveIcon, PlusIcon, PushPinIcon } from 'phosphor-svelte';
	import { session } from '#lib/stores/session.svelte';
	import { canWrite } from '#lib/auth/roles';
	import FriendlyNotice from '#lib/components/FriendlyNotice.svelte';
	import type { PageProps } from './$types';
	import type { AgreementCategory } from '#lib/types';

	let { data }: PageProps = $props();

	const canEdit = $derived(canWrite(session.profile?.role));

	const categories: { value: AgreementCategory; label: string }[] = [
		{ value: 'wip', label: 'WIP' },
		{ value: 'dod', label: 'Definición de terminado' },
		{ value: 'review_sla', label: 'SLA de revisión' },
		{ value: 'publicacion', label: 'Publicación' },
		{ value: 'otro', label: 'Otro' }
	];

	function categoryLabel(value: AgreementCategory) {
		return categories.find((item) => item.value === value)?.label ?? 'Otro';
	}
</script>

<svelte:head>
	<title>Acuerdos · FlowDesk</title>
</svelte:head>

<section class="space-y-6">
	<header class="card border border-base-300 bg-neutral text-neutral-content shadow-sm">
		<div class="card-body gap-3 p-6 sm:p-8">
			<span class="badge badge-sm border-white/15 bg-white/10 text-neutral-content/75">FASE 5 · ACUERDOS</span>
			<h1 class="font-display text-3xl leading-tight sm:text-4xl" title="Reglas escritas antes de la discusión; se revisan en el planning">Acuerdos del equipo</h1>
			<p class="max-w-2xl text-sm text-neutral-content/70">
				Reglas escritas antes de la discusión. Se fijan arriba, se revisan en el planning y no dependen de la memoria de nadie.
			</p>
		</div>
	</header>

	{#if data.loadError}
		<div class="mb-4">
			<FriendlyNotice
				title="No pudimos abrir los acuerdos"
				message="Los acuerdos siguen guardados. Intenta de nuevo en un momento."
				detail={data.loadError}
			/>
		</div>
	{/if}

	{#if canEdit}
		<section class="card border border-base-300 bg-base-100 shadow-sm" aria-labelledby="new-agreement-title">
			<div class="card-body gap-4 p-5">
				<h2 id="new-agreement-title" class="font-display text-xl" title="Redacta una regla corta, verificable y con dueño">Nuevo acuerdo</h2>
				<form method="POST" action="?/create" class="grid gap-3 sm:grid-cols-[minmax(0,1fr)_14rem_auto] sm:items-end">
					<label class="form-control w-full">
						<span class="label-text mb-1 text-xs font-semibold uppercase tracking-[0.14em] text-base-content/55">Acuerdo</span>
						<textarea
							name="text"
							class="textarea textarea-bordered min-h-20 w-full border-base-300 bg-base-100"
							placeholder="Ej.: máximo una tarjeta en curso por persona."
							maxlength="500"
							required
						></textarea>
					</label>
					<div class="form-control w-full">
						<span class="label-text mb-1 text-xs font-semibold uppercase tracking-[0.14em] text-base-content/55">Categoría</span>
						<select name="category" class="select select-bordered w-full border-base-300 bg-base-100">
							{#each categories as item}
								<option value={item.value}>{item.label}</option>
							{/each}
						</select>
						<label class="mt-2 flex cursor-pointer items-center gap-2 text-xs text-base-content/60">
							<input type="checkbox" name="pinned" class="checkbox checkbox-xs checkbox-accent" checked />
							Fijar arriba
						</label>
					</div>
					<button class="btn btn-accent sm:mb-6" type="submit">
						<PlusIcon size={16} weight="bold" />
						Añadir
					</button>
				</form>
			</div>
		</section>
	{/if}

	<section class="space-y-3" aria-labelledby="agreements-title">
		<div class="flex items-center justify-between gap-3">
			<h2 id="agreements-title" class="font-display text-xl" title="Acuerdos activos que el equipo puede citar en una conversación">Vigentes</h2>
			<span class="badge badge-outline border-base-300 text-base-content/60">{data.agreements.length}</span>
		</div>

		{#if data.agreements.length === 0}
			<div class="card border border-dashed border-base-300 bg-base-100 p-8 text-center text-sm text-base-content/55">
				Todavía no hay acuerdos escritos. El primero suele ser el WIP.
			</div>
		{:else}
			<ul class="space-y-3">
				{#each data.agreements as agreement (agreement.id)}
					<li class="card border border-base-300 bg-base-100 shadow-sm">
						<div class="card-body gap-3 p-5">
							<div class="flex flex-wrap items-start justify-between gap-2">
								<div class="flex flex-wrap items-center gap-2">
									<span class="badge badge-sm border-base-300 bg-base-200 text-base-content/70">
										{categoryLabel(agreement.category)}
									</span>
									{#if agreement.pinned}
										<span class="badge badge-sm badge-accent gap-1">
											<PushPinIcon size={11} weight="fill" />
											Fijado
										</span>
									{/if}
								</div>
								<time class="text-xs text-base-content/45" datetime={agreement.created_at}>
									{new Date(agreement.created_at).toLocaleDateString('es-MX')}
								</time>
							</div>

							<p class="text-sm leading-relaxed">{agreement.text}</p>

							{#if canEdit}
								<details class="group">
									<summary class="cursor-pointer text-xs font-semibold text-accent marker:content-none">
										Editar
									</summary>
									<form method="POST" action="?/update" class="mt-3 grid gap-3 sm:grid-cols-[minmax(0,1fr)_14rem_auto] sm:items-end">
										<input type="hidden" name="id" value={agreement.id} />
										<label class="form-control w-full">
											<span class="sr-only">Texto del acuerdo</span>
											<textarea
												name="text"
												class="textarea textarea-bordered min-h-20 w-full border-base-300 bg-base-100"
												maxlength="500"
												required
											>{agreement.text}</textarea>
										</label>
										<div class="form-control w-full">
											<span class="sr-only">Categoría</span>
											<select name="category" class="select select-bordered w-full border-base-300 bg-base-100">
												{#each categories as item}
													<option value={item.value} selected={item.value === agreement.category}>{item.label}</option>
												{/each}
											</select>
											<label class="mt-2 flex cursor-pointer items-center gap-2 text-xs text-base-content/60">
												<input
													type="checkbox"
													name="pinned"
													class="checkbox checkbox-xs checkbox-accent"
													checked={agreement.pinned}
												/>
												Fijar arriba
											</label>
										</div>
										<button class="btn btn-sm btn-accent sm:mb-6" type="submit">Guardar</button>
									</form>
								</details>

								<form method="POST" action="?/archive" class="pt-1">
									<input type="hidden" name="id" value={agreement.id} />
									<button
										class="btn btn-ghost btn-xs gap-1 text-base-content/50 hover:text-warning"
										type="submit"
										onclick={(event) => {
											if (!confirm('¿Archivar este acuerdo? Dejará de mostrarse, pero no se borra.')) {
												event.preventDefault();
											}
										}}
									>
										<ArchiveIcon size={13} />
										Archivar
									</button>
								</form>
							{/if}
						</div>
					</li>
				{/each}
			</ul>
		{/if}
	</section>
</section>
