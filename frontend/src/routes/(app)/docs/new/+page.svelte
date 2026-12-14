<script lang="ts">
	import { ArrowLeftIcon, BooksIcon, TextAaIcon } from 'phosphor-svelte';
	import { DOC_TYPES, DOC_TYPE_META } from '#lib/docs/meta';
	import type { DocumentStatus, DocumentType } from '#lib/types';

	let {
		data,
		form
	}: {
		data: { profile: { role: string } | null };
		form: { error?: string; title?: string; type?: string; status?: string; body?: string } | null;
	} = $props();

	let title = $state(form?.title ?? '');
	let type = $state<DocumentType>((form?.type as DocumentType) ?? 'adr');
	let status = $state<DocumentStatus>((form?.status as DocumentStatus) ?? 'draft');
	let body = $state(form?.body ?? DOC_TYPE_META.adr.template);

	const canEdit = $derived(data.profile?.role !== 'patron');

	function changeType(next: DocumentType) {
		type = next;
		if (!body.trim() || DOC_TYPES.some((candidate) => body === DOC_TYPE_META[candidate].template)) {
			body = DOC_TYPE_META[next].template;
		}
	}
</script>

<svelte:head>
	<title>Nuevo documento · FlowDesk</title>
</svelte:head>

<div class="mx-auto w-full max-w-4xl animate-rise">
	<a href="/docs" class="btn btn-ghost btn-sm mb-3 gap-1.5 px-2 text-base-content/65">
		<ArrowLeftIcon size={15} />
		Volver a documentación
	</a>

	<header class="mb-4 rounded-2xl border border-base-300 bg-base-100 p-5 shadow-sm">
		<span class="badge badge-sm border-base-300 bg-base-200/60 font-mono text-[10px]">DOC</span>
		<h1 class="mt-2 font-display text-3xl tracking-tight">Nuevo documento</h1>
		<p class="mt-1 max-w-2xl text-sm leading-relaxed text-base-content/60">
			Markdown simple con vista previa. El código DOC-XXX se asigna al guardar.
		</p>
	</header>

	{#if form?.error}
		<div role="alert" class="alert alert-warning mb-3 text-sm"><span>{form.error}</span></div>
	{/if}
	{#if !canEdit}
		<div role="alert" class="alert alert-warning mb-3 text-sm">
			<span>Tu rol es de solo lectura; el formulario no se enviará.</span>
		</div>
	{/if}

	<form method="POST" class="space-y-4">
		<section class="rounded-2xl border border-base-300 bg-base-100 p-5 shadow-sm">
			<div class="grid gap-4 sm:grid-cols-[1fr_15rem]">
				<label class="block">
					<span class="mb-1.5 block text-sm font-medium">Título</span>
					<input
						name="title"
						bind:value={title}
						maxlength={200}
						required
						class="input input-bordered w-full bg-base-100"
						placeholder="ADR-001 · Usar workers para el frontend"
					/>
				</label>
				<label class="block">
					<span class="mb-1.5 block text-sm font-medium">Tipo</span>
					<select
						name="type"
						bind:value={type}
						onchange={(event) => changeType(event.currentTarget.value as DocumentType)}
						class="select select-bordered w-full bg-base-100"
					>
						{#each DOC_TYPES as option (option)}
							<option value={option}>{DOC_TYPE_META[option].short} · {DOC_TYPE_META[option].label}</option>
						{/each}
					</select>
				</label>
			</div>
			<div class="mt-4 flex flex-wrap items-center justify-between gap-3">
				<p class="flex items-center gap-1.5 text-[11px] text-base-content/55">
					<TextAaIcon size={13} />
					{DOC_TYPE_META[type].description}
				</p>
				<select name="status" bind:value={status} class="select select-bordered select-sm w-auto bg-base-100">
					<option value="draft">Borrador</option>
					<option value="active">Activo</option>
				</select>
			</div>
		</section>

		<section class="rounded-2xl border border-base-300 bg-base-100 shadow-sm">
			<header class="flex items-center justify-between border-b border-base-200 px-4 py-3">
				<div class="flex items-center gap-2">
					<BooksIcon size={16} class="text-primary" />
					<h2 class="text-sm font-semibold">Contenido Markdown</h2>
				</div>
				<button
					type="button"
					class="btn btn-ghost btn-xs"
					onclick={() => (body = DOC_TYPE_META[type].template)}
				>
					Insertar plantilla
				</button>
			</header>
			<textarea
				name="body_md"
				bind:value={body}
				rows={18}
				class="textarea min-h-[28rem] w-full resize-y rounded-none border-0 bg-base-100 font-mono text-xs leading-relaxed focus:outline-none"
				placeholder="# Contexto…"
			></textarea>
		</section>

		<div class="flex justify-end gap-2">
			<a href="/docs" class="btn btn-ghost">Cancelar</a>
			<button type="submit" class="btn btn-primary" disabled={!canEdit}>Crear documento</button>
		</div>
	</form>
</div>
