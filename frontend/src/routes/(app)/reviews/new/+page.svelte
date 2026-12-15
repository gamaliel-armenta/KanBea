<script lang="ts">
	import { goto } from '$app/navigation';
	import type { PageData } from './$types';
	import { ArrowLeftIcon, GitPullRequestIcon, ListChecksIcon } from 'phosphor-svelte';
	import { getSupabase } from '#lib/supabase/client';
	import { session } from '#lib/stores/session.svelte';
	import { buildChecklist, REVIEW_TEMPLATES, reviewTemplate } from '#lib/reviews/templates';
	import type { ReviewType } from '#lib/types';

	let { data }: { data: PageData } = $props();

	let reviewerId = $state('');
	let taskId = $state('');
	let artifactName = $state('');
	let prUrl = $state('');
	let reviewType = $state<ReviewType>('crn');
	let complexity = $state(17);
	let notes = $state('');
	let saving = $state(false);
	let error = $state<string | null>(null);

	const reviewerOptions = $derived(
		data.profiles.filter((profile) => profile.id !== data.currentUserId)
	);
	const selectedTemplate = $derived(reviewTemplate(reviewType));
	const checklist = $derived(buildChecklist(reviewType));

	$effect(() => {
		if (!reviewerId && reviewerOptions[0]) reviewerId = reviewerOptions[0].id;
	});

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		if (saving) return;
		error = null;
		if (!reviewerId) {
			error = 'Elige un revisor distinto de ti.';
			return;
		}
		if (!artifactName.trim() && !taskId) {
			error = 'Indica el artefacto revisado o selecciona una tarjeta.';
			return;
		}

		saving = true;
		try {
			const { data: created, error: insertError } = await getSupabase()
				.from('reviews')
				.insert({
					task_id: taskId || null,
					artifact_name: artifactName.trim() || null,
					review_type: reviewType,
					complexity,
					pr_url: prUrl.trim() || null,
					reviewer_id: reviewerId,
					status: 'pending',
					result: 'pending',
					checklist,
					notes: notes.trim() || null
				})
				.select('id')
				.single();

			if (insertError) throw new Error(insertError.message);
			if (!created) throw new Error('No se recibió el ID de la revisión.');
			await goto(`/reviews/${created.id}`);
		} catch (err) {
			error = err instanceof Error ? err.message : 'No pudimos crear la revisión.';
		} finally {
			saving = false;
		}
	}
</script>

<svelte:head>
	<title>Nueva revisión · KanBea</title>
</svelte:head>

<div class="mx-auto w-full max-w-4xl animate-rise">
	<a href="/reviews" class="btn btn-ghost btn-sm mb-3 gap-1.5 px-2 text-base-content/65">
		<ArrowLeftIcon size={15} />
		Volver a revisiones
	</a>

	<header class="mb-4 rounded-2xl border border-base-300 bg-base-100 p-5 shadow-sm">
		<span class="badge badge-sm border-base-300 bg-base-200/60 font-mono text-[10px]">RXP</span>
		<h1 class="mt-2 font-display text-3xl tracking-tight">Nueva revisión por par</h1>
		<p class="mt-1 max-w-2xl text-sm leading-relaxed text-base-content/70">
			Elige el artefacto y el checklist. El código RXP se asigna al guardar.
		</p>
	</header>

	{#if data.loadError}
		<div role="alert" class="alert alert-warning mb-3 text-sm"><span>{data.loadError}</span></div>
	{/if}
	{#if error}
		<div role="alert" class="alert alert-warning mb-3 text-sm"><span>{error}</span></div>
	{/if}

	<form class="space-y-4" onsubmit={submit}>
		<section class="rounded-2xl border border-base-300 bg-base-100 p-5 shadow-sm">
			<div class="grid gap-4 sm:grid-cols-2">
				<label class="block sm:col-span-2">
					<span class="mb-1.5 block text-sm font-medium">Artefacto revisado</span>
					<input
						bind:value={artifactName}
						maxlength={200}
						class="input input-bordered w-full bg-base-100"
						placeholder="Ej. CRN de facturación · HU-023 · PR #41"
					/>
				</label>

				<label class="block">
					<span class="mb-1.5 block text-sm font-medium">Tarjeta relacionada</span>
					<select bind:value={taskId} class="select select-bordered w-full bg-base-100">
						<option value="">Sin tarjeta</option>
						{#each data.tasks as task (task.id)}
							<option value={task.id}>{task.code} · {task.title}</option>
						{/each}
					</select>
				</label>

				<label class="block">
					<span class="mb-1.5 block text-sm font-medium">Revisor</span>
					<select bind:value={reviewerId} class="select select-bordered w-full bg-base-100">
						{#each reviewerOptions as profile (profile.id)}
							<option value={profile.id}>{profile.display_name}</option>
						{/each}
					</select>
					{#if reviewerOptions.length === 0}
						<span class="mt-1 block text-[11px] text-base-content/70">
							Necesitas al menos otra cuenta del equipo para revisar.
						</span>
					{/if}
				</label>

				<label class="block">
					<span class="mb-1.5 block text-sm font-medium">Tipo de revisión</span>
					<select bind:value={reviewType} class="select select-bordered w-full bg-base-100">
						{#each REVIEW_TEMPLATES as template (template.id)}
							<option value={template.id}>{template.label}</option>
						{/each}
					</select>
					<span class="mt-1 block text-[11px] text-base-content/70">{selectedTemplate.description}</span>
				</label>

				<label class="block">
					<span class="mb-1.5 block text-sm font-medium">Complejidad (0–100)</span>
					<input
						type="number"
						min="0"
						max="100"
						bind:value={complexity}
						class="input input-bordered w-full bg-base-100"
					/>
				</label>

				<label class="block sm:col-span-2">
					<span class="mb-1.5 block text-sm font-medium">PR o enlace de referencia</span>
					<input
						bind:value={prUrl}
						class="input input-bordered w-full bg-base-100"
						placeholder="https://github.com/⬦"
					/>
				</label>

				<label class="block sm:col-span-2">
					<span class="mb-1.5 block text-sm font-medium">Notas para el revisor</span>
					<textarea
						bind:value={notes}
						rows={3}
						class="textarea textarea-bordered w-full bg-base-100 leading-relaxed"
						placeholder="Contexto, riesgos o dónde mirar primero⬦"
					></textarea>
				</label>
			</div>
		</section>

		<section class="rounded-2xl border border-base-300 bg-base-100 p-5 shadow-sm">
			<div class="flex flex-wrap items-center justify-between gap-2">
				<div class="flex items-center gap-2">
					<span class="grid h-8 w-8 place-items-center rounded-lg bg-primary/10 text-primary">
						<ListChecksIcon size={17} weight="duotone" />
					</span>
					<div>
						<h2 class="text-sm font-semibold">Checklist incluido</h2>
						<p class="text-[11px] text-base-content/70">
							{checklist.length} puntos · se pueden marcar después
						</p>
					</div>
				</div>
				<span class="badge badge-sm border-base-300 bg-base-200/60 font-mono text-[10px]">
					{data.currentUserId ? 'RXP automático' : ''}
				</span>
			</div>
			<ul class="mt-3 grid gap-1.5 text-xs text-base-content/70 sm:grid-cols-2">
				{#each checklist as item (item.id)}
					<li class="flex items-start gap-2 rounded-lg bg-base-200/40 px-2.5 py-1.5">
						<GitPullRequestIcon size={13} class="mt-0.5 shrink-0 text-base-content/70" />
						<span>{item.label}</span>
					</li>
				{/each}
			</ul>
			{#if session.profile?.role === 'patron'}
				<p class="mt-3 text-xs text-base-content/70">El rol patrón no puede crear revisiones.</p>
			{/if}
		</section>

		<div class="flex justify-end gap-2">
			<a href="/reviews" class="btn btn-ghost">Cancelar</a>
			<button
				type="submit"
				class="btn btn-primary"
				disabled={saving || reviewerOptions.length === 0 || session.profile?.role === 'patron'}
			>
				{#if saving}<span class="loading loading-spinner loading-xs"></span>{/if}
				{saving ? 'Creando⬦' : 'Crear revisión'}
			</button>
		</div>
	</form>
</div>
