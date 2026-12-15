<script lang="ts">
	import { onMount } from 'svelte';
	import { apiFetch } from '#lib/api/client';
	import { TASK_KINDS, type Profile, type Task, type TaskKind, type TaskSize } from '#lib/types';

	let {
		profiles,
		defaultOwnerId = '',
		onClose,
		onSaved
	}: {
		profiles: Profile[];
		defaultOwnerId?: string;
		onClose: () => void;
		onSaved: (task: Task) => void;
	} = $props();

	let dialogEl = $state<HTMLDialogElement | null>(null);
	let title = $state('');
	let description = $state('');
	let ownerId = $state('');
	let kind = $state<TaskKind>('frontend');
	let size = $state<TaskSize>('M');
	let dueDate = $state('');
	let pending = $state(false);
	let saving = $state(false);
	let error = $state<string | null>(null);

	const sizeOptions = [
		{ value: 'S', label: 'S · 1-2 h' },
		{ value: 'M', label: 'M · medio día' },
		{ value: 'L', label: 'L · 1 día o más' }
	] as const;

	const ownerOptions = $derived([
		{ value: '', label: 'Sin dueño' },
		...profiles.map((profile) => ({ value: profile.id, label: profile.display_name }))
	]);

	onMount(() => {
		ownerId = defaultOwnerId;
		dialogEl?.showModal();
	});

	async function create(event: SubmitEvent) {
		event.preventDefault();
		if (saving) return;
		error = null;
		if (title.trim().length < 3) {
			error = 'El título debe tener al menos 3 caracteres.';
			return;
		}

		saving = true;
		try {
			const created = await apiFetch<Task>('/api/tasks', {
				method: 'POST',
				body: JSON.stringify({
					title: title.trim(),
					description: description.trim(),
					ownerId: ownerId || null,
					kind,
					size,
					dueDate: dueDate || null,
					prUrl: null,
					evidence: null,
					pending
				})
			});
			onSaved(created);
			dialogEl?.close();
		} catch (err) {
			error = err instanceof Error ? err.message : 'No pudimos crear la tarjeta.';
		} finally {
			saving = false;
		}
	}
</script>

<dialog
	bind:this={dialogEl}
	class="modal modal-bottom sm:modal-middle"
	aria-labelledby="create-title"
	onclose={onClose}
>
	<form class="modal-box max-w-xl overflow-hidden border border-base-300 bg-base-100 p-0" onsubmit={create}>
		<header class="flex items-start justify-between gap-4 border-b border-base-200 px-5 py-4">
			<div>
				<p class="text-[10px] font-semibold uppercase tracking-[0.18em] text-primary">Nueva tarjeta</p>
				<h2 id="create-title" class="mt-1 font-display text-2xl tracking-tight text-base-content">
					Captura una idea
				</h2>
				<p class="mt-1 text-xs leading-relaxed text-base-content/70">
					Entra a la bandeja. Para iniciarla necesitará dueño y criterios claros.
				</p>
			</div>
			<button
				type="button"
				class="btn btn-ghost btn-sm btn-circle"
				aria-label="Cerrar"
				onclick={() => dialogEl?.close()}
				disabled={saving}
			>
				✕
			</button>
		</header>

		<div class="modal-scroll max-h-[70vh] space-y-4 overflow-y-auto px-5 py-4">
			{#if error}
				<div role="alert" class="alert alert-warning text-sm">
					<span>{error}</span>
				</div>
			{/if}

			<label class="block">
				<span class="mb-1.5 block text-sm font-medium text-base-content/80">Título</span>
				<input
					bind:value={title}
					maxlength={200}
					class="input input-bordered w-full bg-base-100"
					placeholder="Implementar endpoint de login con tests"				/>
			</label>

			<label class="block">
				<span class="mb-1.5 block text-sm font-medium text-base-content/80">
					Descripción y criterios de aceptación
				</span>
				<textarea
					bind:value={description}
					rows={4}
					maxlength={10000}
					class="textarea textarea-bordered w-full bg-base-100 leading-relaxed"
					placeholder="Qué incluye, qué no, y cómo se comprueba que está terminado…"
				></textarea>
			</label>

			<label class="block">
				<span class="mb-1.5 block text-sm font-medium text-base-content/80">Tipo de tarjeta</span>
				<select bind:value={kind} class="select select-bordered w-full bg-base-100">
					{#each TASK_KINDS as option (option.value)}
						<option value={option.value}>{option.prefix} · {option.label}</option>
					{/each}
				</select>
				<span class="mt-1 block text-[11px] text-base-content/70">
					{TASK_KINDS.find((option) => option.value === kind)?.hint}
				</span>
			</label>

			<div class="grid gap-4 sm:grid-cols-2">
				<label class="block">
					<span class="mb-1.5 block text-sm font-medium text-base-content/80">Dueño único</span>
					<select bind:value={ownerId} class="select select-bordered w-full bg-base-100">
						{#each ownerOptions as option (option.value)}
							<option value={option.value}>{option.label}</option>
						{/each}
					</select>
					<span class="mt-1 block text-[11px] text-base-content/70">
						Queda contigo por defecto; cámbialo si la tarea es de otra persona.
					</span>
				</label>

				<label class="block">
					<span class="mb-1.5 block text-sm font-medium text-base-content/80">Tamaño</span>
					<select bind:value={size} class="select select-bordered w-full bg-base-100">
						{#each sizeOptions as option (option.value)}
							<option value={option.value}>{option.label}</option>
						{/each}
					</select>
				</label>
			</div>

			<label class="block">
				<span class="mb-1.5 block text-sm font-medium text-base-content/80">
					Fecha compromiso <span class="font-normal text-base-content/70">(opcional)</span>
				</span>
				<input
					type="date"
					bind:value={dueDate}
					class="input input-bordered w-full bg-base-100"
				/>
			</label>

			<label class="flex items-center gap-2 text-sm text-base-content/80">
				<input type="checkbox" bind:checked={pending} class="checkbox checkbox-primary checkbox-sm" />
				<span>Pendiente <span class="text-xs text-base-content/60">(se muestra en su propia columna)</span></span>
			</label>
		</div>

		<footer class="modal-actions modal-action m-0 border-t border-base-200 bg-base-200/30 px-5 py-4">
			<button type="button" class="btn btn-ghost" onclick={() => dialogEl?.close()} disabled={saving}>
				Cancelar
			</button>
			<button type="submit" class="btn btn-primary" disabled={saving}>
				{#if saving}
					<span class="loading loading-spinner loading-xs" aria-hidden="true"></span>
				{/if}
				{saving ? 'Creando…' : 'Crear tarjeta'}
			</button>
		</footer>
	</form>

	<form method="dialog" class="modal-backdrop">
		<button aria-label="Cerrar">close</button>
	</form>
</dialog>
