<script lang="ts">
	import { enhance } from '$app/forms';
	import type { SubmitFunction } from '$app/forms';
	import { invalidateAll } from '$app/navigation';
	import {
		ArrowClockwiseIcon,
		PencilSimpleIcon,
		PlusIcon,
		TrashIcon
	} from 'phosphor-svelte';
	import type { PageData } from './$types';
	import { session } from '#lib/stores/session.svelte';
	import { MODULE_META, PROJECT_MODULES, type ModuleName } from '#lib/project/modules';
	import { canWrite, isLead } from '#lib/auth/roles';
	import FriendlyNotice from '#lib/components/FriendlyNotice.svelte';
	import Mascot from '#lib/components/Mascot.svelte';
	import ProjectTabs from '#lib/components/ProjectTabs.svelte';

	let { data }: { data: PageData } = $props();

	interface AnyRecord extends Record<string, any> {
		id?: string;
		code?: string;
		title?: string;
		status?: string;
		owner_id?: string | null;
	}

	const module = $derived(data.module as ModuleName);
	const meta = $derived(MODULE_META[module]);
	const items = $derived((data.items ?? []) as AnyRecord[]);
	const profiles = $derived((data.profiles ?? []) as { id: string; display_name: string }[]);
	const tasks = $derived((data.tasks ?? []) as { id: string; code: string; title: string }[]);
	const canEdit = $derived(canWrite(session.profile?.role));
	const canDelete = $derived(isLead(session.profile?.role));

	const nameById = $derived(new Map(profiles.map((profile) => [profile.id, profile.display_name])));
	const taskByCode = $derived(new Map(tasks.map((task) => [task.id, task.code])));
	const ownerName = (id: string | null | undefined) =>
		id ? (nameById.get(id) ?? 'Sin dueño') : 'Sin dueño';

	const statusOptions: Record<ModuleName, { value: string; label: string }[]> = {
		requirements: [
			{ value: 'backlog', label: 'Backlog' },
			{ value: 'analizando', label: 'Analizando' },
			{ value: 'aprobado', label: 'Aprobado' },
			{ value: 'en_progreso', label: 'En progreso' },
			{ value: 'hecho', label: 'Hecho' },
			{ value: 'rechazado', label: 'Rechazado' }
		],
		risks: [
			{ value: 'abierto', label: 'Abierto' },
			{ value: 'mitigando', label: 'Mitigando' },
			{ value: 'cerrado', label: 'Cerrado' }
		],
		decisions: [
			{ value: 'propuesta', label: 'Propuesta' },
			{ value: 'aceptada', label: 'Aceptada' },
			{ value: 'rechazada', label: 'Rechazada' },
			{ value: 'reemplazada', label: 'Reemplazada' }
		]
	};

	let search = $state('');
	let statusFilter = $state('all');
	let editing = $state<AnyRecord | null>(null);
	let isNew = $state(false);
	let dialogEl = $state<HTMLDialogElement | undefined>(undefined);
	let formError = $state<string | null>(null);
	let formDetail = $state<string | null>(null);
	let notice = $state<string | null>(null);

	const filtered = $derived(
		items.filter((item) => {
			const haystack = JSON.stringify(item).toLowerCase();
			return (
				(!search.trim() || haystack.includes(search.trim().toLowerCase())) &&
				(statusFilter === 'all' || item.status === statusFilter)
			);
		})
	);

	const statusLabel = (value: string | undefined) =>
		statusOptions[module].find((option) => option.value === value)?.label ?? value ?? '—';

	const riskPriorityClass = (value: string) =>
		value === 'alta' ? 'badge-warning' : value === 'media' ? 'badge-neutral' : 'badge-success';

	function defaults(forModule: ModuleName): AnyRecord {
		const base = {
			title: '',
			status: statusOptions[forModule][0]?.value,
			owner_id: session.profile?.id ?? '',
			task_id: ''
		};
		if (forModule === 'requirements') {
			return { ...base, role: '', need: '', benefit: '', acceptance_criteria: '', priority: 'media', size: 'M' };
		}
		if (forModule === 'risks') {
			return { ...base, description: '', probability: 5, impact: 5, mitigation: '', contingency: '' };
		}
		return {
			...base,
			context: '',
			alternatives: '',
			decision: '',
			justification: '',
			consequences: '',
			risks: '',
			contingency: '',
			decided_at: ''
		};
	}

	function openCreate() {
		formError = null;
		formDetail = null;
		editing = defaults(module);
		isNew = true;
		dialogEl?.showModal();
	}

	function openEdit(item: AnyRecord) {
		formError = null;
		formDetail = null;
		editing = {
			...item,
			owner_id: item.owner_id ?? '',
			task_id: item.task_id ?? ''
		};
		isNew = false;
		dialogEl?.showModal();
	}

	function closeDialog() {
		dialogEl?.close();
		editing = null;
		formError = null;
		formDetail = null;
	}

	const enhanceForm: SubmitFunction = () => {
		return async ({ update, result }) => {
			await update({ reset: false });
			if (result.type === 'success') {
				notice = 'Listo, guardamos el registro.';
				closeDialog();
			} else if (result.type === 'failure') {
				formError = String(result.data?.error ?? 'No pudimos guardar el registro. Inténtalo otra vez.');
				formDetail = result.data?.detail ? String(result.data.detail) : null;
			}
		};
	};
</script>

<svelte:head>
	<title>{meta.label} · FlowDesk</title>
</svelte:head>

<div class="mx-auto w-full max-w-[96rem] space-y-4 animate-rise">
	<header class="card border-4 border-base-300 bg-neutral text-neutral-content shadow-sm" title={`Módulo de ${meta.label.toLowerCase()} del proyecto`}>
		<div class="card-body gap-4 p-5 sm:p-7">
			<div class="flex flex-wrap items-start justify-between gap-4">
				<div class="flex items-start gap-3">
					<Mascot size={54} mood="happy" class="mt-1 hidden text-neutral-content sm:block" />
					<div>
						<span class="badge badge-sm border-white/15 bg-white/10 text-neutral-content/75" title="Área del proyecto a la que pertenece este módulo">
							PROYECTO · {meta.table.toUpperCase()}
						</span>
						<h1 class="mt-3 font-display text-3xl leading-tight sm:text-4xl" title={meta.description}>{meta.label}</h1>
						<p class="mt-2 max-w-2xl text-sm text-neutral-content/70">{meta.description}</p>
					</div>
				</div>
				<div class="flex flex-wrap items-center gap-2">
					<button
						type="button"
						class="btn btn-ghost border-white/15 text-neutral-content/80 hover:bg-white/10 hover:text-neutral-content"
						title="Actualizar el módulo y traer los últimos cambios"
						onclick={() => void invalidateAll()}
					>
						<ArrowClockwiseIcon size={16} />
						Actualizar
					</button>
					{#if canEdit}
						<button type="button" class="btn btn-accent gap-1.5" title={`Crear un ${meta.singular} nuevo`} onclick={openCreate}>
							<PlusIcon size={16} weight="bold" />
							Nuevo {meta.singular}
						</button>
					{/if}
				</div>
			</div>
		</div>
	</header>

	<div class="flex flex-wrap items-center gap-2">
		<ProjectTabs active={module} />
		<span class="badge badge-outline border-base-300 text-base-content/65" title="Registros visibles con los filtros actuales">
			{filtered.length} de {items.length}
		</span>
	</div>

	{#if notice}
		<FriendlyNotice tone="success" compact title="Todo listo" message={notice} />
	{/if}

	{#if data.loadError}
		<FriendlyNotice
			title={`No pudimos abrir ${meta.label.toLowerCase()}`}
			message={data.loadError}
			detail={data.loadDetail}
		/>
	{/if}

	<div class="card border-4 border-base-300 bg-base-100 shadow-sm">
		<div class="card-body gap-4 p-4 sm:p-5">
			<div class="flex flex-col gap-2 sm:flex-row sm:items-center">
				<label class="input input-bordered input-sm flex flex-1 items-center gap-2" title="Busca por código, título o contenido">
					<span class="text-base-content/45">Buscar</span>
					<input type="search" class="grow" placeholder="Código, título, contenido…" bind:value={search} />
				</label>
				<select class="select select-bordered select-sm w-full sm:w-48" bind:value={statusFilter} aria-label="Filtrar por estado" title="Filtra los registros por su estado">
					<option value="all">Todos los estados</option>
					{#each statusOptions[module] as option}
						<option value={option.value}>{option.label}</option>
					{/each}
				</select>
			</div>

			{#if filtered.length === 0}
				<div class="flex flex-col items-center rounded-xl border border-dashed border-base-300 px-4 py-10 text-center">
					<Mascot size={64} mood="thinking" class="text-base-content" />
					<p class="mt-2 font-display text-xl text-base-content/70">Sin registros por aquí</p>
					<p class="mt-1 max-w-md text-sm text-base-content/50">
						{items.length === 0
							? `Aún no hay ${meta.label.toLowerCase()}. Cuando escribas el primero, aparecerá aquí.`
							: 'Ningún registro coincide con el filtro. Prueba con otra búsqueda o cambia el estado.'}
					</p>
					{#if canEdit && items.length === 0}
						<button type="button" class="btn btn-primary btn-sm mt-4" title={`Crear el primer ${meta.singular}`} onclick={openCreate}>
							<PlusIcon size={15} />
							Crear {meta.singular}
						</button>
					{/if}
				</div>
			{:else}
				<div class="grid gap-3 lg:grid-cols-2">
					{#each filtered as item (item.id)}
						<article class="card border-4 border-base-300 bg-base-100 shadow-sm" title={`${item.code ?? ''} · ${item.title ?? ''}`}>
							<div class="card-body gap-2 p-4">
								<div class="flex flex-wrap items-start justify-between gap-2">
									<div class="flex flex-wrap items-center gap-2">
										<span class="badge badge-sm border-base-300 bg-base-200 font-mono text-[10px] text-base-content/70" title="Código del registro">{item.code}</span>
										<span class="badge badge-sm border-base-300 bg-base-100 text-base-content/70" title="Estado actual">{statusLabel(item.status)}</span>
										{#if module === 'risks'}
											<span class="badge badge-sm {riskPriorityClass(item.priority)}" title="Prioridad según probabilidad e impacto">{item.priority}</span>
										{/if}
									</div>
									{#if canEdit}
										<div class="flex items-center gap-1">
											<button type="button" class="btn btn-ghost btn-xs gap-1 text-primary" title={`Editar ${meta.singular}`} onclick={() => openEdit(item)}>
												<PencilSimpleIcon size={13} />
												Editar
											</button>
											{#if canDelete}
												<form
													method="post"
													action="?/delete"
													use:enhance
													onsubmit={(event) => {
														if (!confirm(`¿Eliminar ${item.code}? Esta acción no se puede deshacer.`)) event.preventDefault();
													}}
												>
													<input type="hidden" name="id" value={item.id} />
													<button type="submit" class="btn btn-ghost btn-xs gap-1 text-base-content/65" title="Eliminar solo está disponible para el lead">
														<TrashIcon size={13} />
														Eliminar
													</button>
												</form>
											{/if}
										</div>
									{/if}
								</div>

								<h2 class="font-display text-lg leading-snug">{item.title}</h2>

								{#if module === 'requirements'}
									<p class="text-sm leading-relaxed text-base-content/75">
										<span class="text-base-content/45">Como</span> {item.role || '—'} ·
										<span class="text-base-content/45">quiero</span> {item.need || '—'} ·
										<span class="text-base-content/45">para</span> {item.benefit || '—'}
									</p>
									{#if item.acceptance_criteria}
										<pre class="max-h-28 overflow-auto whitespace-pre-wrap rounded-lg bg-base-200/60 p-2 text-xs leading-relaxed text-base-content/70" title="Criterios de aceptación">{item.acceptance_criteria}</pre>
									{/if}
									<div class="flex flex-wrap gap-1.5 text-[11px] text-base-content/55">
										<span>Prioridad: {item.priority}</span>
										<span>· Tamaño: {item.size}</span>
										<span>· Dueño: {ownerName(item.owner_id)}</span>
										{#if item.task_id}<span>· Tarea: {taskByCode.get(item.task_id) ?? '—'}</span>{/if}
									</div>
								{:else if module === 'risks'}
									{#if item.description}<p class="text-sm leading-relaxed text-base-content/75">{item.description}</p>{/if}
									<div class="grid gap-2 rounded-lg bg-base-200/50 p-3 text-xs sm:grid-cols-3" title="Magnitud = probabilidad × impacto">
										<div><span class="block text-base-content/45">Probabilidad</span><strong>{item.probability}</strong></div>
										<div><span class="block text-base-content/45">Impacto</span><strong>{item.impact}</strong></div>
										<div><span class="block text-base-content/45">Magnitud</span><strong>{item.magnitude}</strong></div>
									</div>
									<p class="text-sm leading-relaxed"><span class="text-base-content/45">Mitigación:</span> {item.mitigation}</p>
									{#if item.contingency}<p class="text-sm leading-relaxed"><span class="text-base-content/45">Contingencia:</span> {item.contingency}</p>{/if}
									<p class="text-[11px] text-base-content/55">Dueño: {ownerName(item.owner_id)}</p>
								{:else}
									{#if item.context}<p class="text-sm leading-relaxed text-base-content/75"><span class="text-base-content/45">Contexto:</span> {item.context}</p>{/if}
									{#if item.decision}<p class="text-sm leading-relaxed"><span class="text-base-content/45">Decisión:</span> {item.decision}</p>{/if}
									{#if item.justification}<p class="text-sm leading-relaxed text-base-content/65"><span class="text-base-content/45">Justificación:</span> {item.justification}</p>{/if}
									<p class="text-[11px] text-base-content/55">
										{ownerName(item.owner_id)}
										{#if item.decided_at} · {item.decided_at}{/if}
									</p>
								{/if}
							</div>
						</article>
					{/each}
				</div>
			{/if}
		</div>
	</div>
</div>

<dialog class="modal" bind:this={dialogEl} onclose={closeDialog}>
	<div class="modal-box max-h-[90dvh] w-11/12 max-w-3xl overflow-y-auto border-4 border-base-300 bg-base-100">
		<div class="flex items-start justify-between gap-3">
			<div class="flex items-start gap-3">
				<Mascot size={46} mood="calm" class="mt-1 text-base-content" />
				<div>
					<p class="text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/45">
						{isNew ? 'Nuevo' : 'Editar'} {meta.singular}
					</p>
					<h2 class="mt-1 font-display text-2xl">{meta.label}</h2>
				</div>
			</div>
			<button type="button" class="btn btn-ghost btn-sm btn-circle" onclick={closeDialog} aria-label="Cerrar" title="Cerrar sin guardar">✕</button>
		</div>

		{#if editing}
			<form method="post" action="?/save" use:enhance={enhanceForm} class="mt-4 space-y-3">
				<input type="hidden" name="id" value={editing.id ?? ''} />

				{#if formError}
					<FriendlyNotice compact title="No pudimos guardar" message={formError} detail={formDetail} />
				{/if}

				<label class="form-control w-full" title="Un título breve y reconocible">
					<span class="label-text text-xs">Título</span>
					<input type="text" name="title" class="input input-bordered input-sm w-full" required minlength="3" maxlength="200" bind:value={editing.title} />
				</label>

				{#if module === 'requirements'}
					<div class="grid gap-3 sm:grid-cols-2">
						<label class="form-control" title="¿Quién necesita esta capacidad?"><span class="label-text text-xs">Como (rol)</span><input name="role" class="input input-bordered input-sm" bind:value={editing.role} /></label>
						<label class="form-control" title="¿Qué necesita hacer?"><span class="label-text text-xs">Quiero (necesidad)</span><input name="need" class="input input-bordered input-sm" bind:value={editing.need} /></label>
					</div>
					<label class="form-control" title="¿Qué mejora obtiene con eso?"><span class="label-text text-xs">Para (beneficio)</span><input name="benefit" class="input input-bordered input-sm" bind:value={editing.benefit} /></label>
					<label class="form-control" title="Escribe un criterio verificable por línea"><span class="label-text text-xs">Criterios de aceptación (uno por línea)</span><textarea name="acceptance_criteria" rows="3" class="textarea textarea-bordered" bind:value={editing.acceptance_criteria}></textarea></label>
					<div class="grid gap-3 sm:grid-cols-2">
						<label class="form-control" title="Alta = primero; baja = puede esperar"><span class="label-text text-xs">Prioridad</span>
							<select name="priority" class="select select-bordered select-sm" bind:value={editing.priority}>
								<option value="alta">Alta</option><option value="media">Media</option><option value="baja">Baja</option>
							</select>
						</label>
						<label class="form-control" title="S = horas, M = día, L = varios días"><span class="label-text text-xs">Tamaño</span>
							<select name="size" class="select select-bordered select-sm" bind:value={editing.size}>
								<option value="S">S</option><option value="M">M</option><option value="L">L</option>
							</select>
						</label>
					</div>
				{:else if module === 'risks'}
					<label class="form-control" title="Qué podría pasar y por qué"><span class="label-text text-xs">Descripción</span><textarea name="description" rows="2" class="textarea textarea-bordered" bind:value={editing.description}></textarea></label>
					<div class="grid gap-3 sm:grid-cols-2">
						<label class="form-control" title="0 = improbable, 10 = muy probable"><span class="label-text text-xs">Probabilidad (0–10)</span><input type="number" name="probability" min="0" max="10" step="0.1" class="input input-bordered input-sm" bind:value={editing.probability} /></label>
						<label class="form-control" title="0 = leve, 10 = crítico"><span class="label-text text-xs">Impacto (0–10)</span><input type="number" name="impact" min="0" max="10" step="0.1" class="input input-bordered input-sm" bind:value={editing.impact} /></label>
					</div>
					<label class="form-control" title="Qué haremos para reducir la probabilidad o el impacto"><span class="label-text text-xs">Mitigación</span><textarea name="mitigation" rows="2" class="textarea textarea-bordered" required bind:value={editing.mitigation}></textarea></label>
					<label class="form-control" title="Qué haremos si el riesgo ocurre"><span class="label-text text-xs">Contingencia</span><textarea name="contingency" rows="2" class="textarea textarea-bordered" bind:value={editing.contingency}></textarea></label>
				{:else}
					<label class="form-control" title="La situación que motivó la decisión"><span class="label-text text-xs">Contexto</span><textarea name="context" rows="2" class="textarea textarea-bordered" bind:value={editing.context}></textarea></label>
					<label class="form-control" title="Qué otras opciones se consideraron"><span class="label-text text-xs">Alternativas</span><textarea name="alternatives" rows="2" class="textarea textarea-bordered" bind:value={editing.alternatives}></textarea></label>
					<label class="form-control" title="Qué se decidió, en una frase clara"><span class="label-text text-xs">Decisión</span><textarea name="decision" rows="2" class="textarea textarea-bordered" bind:value={editing.decision}></textarea></label>
					<label class="form-control" title="Por qué esta opción y no otra"><span class="label-text text-xs">Justificación</span><textarea name="justification" rows="2" class="textarea textarea-bordered" bind:value={editing.justification}></textarea></label>
					<div class="grid gap-3 sm:grid-cols-2">
						<label class="form-control" title="Qué cambia después de la decisión"><span class="label-text text-xs">Consecuencias</span><textarea name="consequences" rows="2" class="textarea textarea-bordered" bind:value={editing.consequences}></textarea></label>
						<label class="form-control" title="Riesgos que aceptamos al decidir"><span class="label-text text-xs">Riesgos</span><textarea name="risks" rows="2" class="textarea textarea-bordered" bind:value={editing.risks}></textarea></label>
					</div>
					<label class="form-control" title="Plan B si la decisión no funciona"><span class="label-text text-xs">Contingencia</span><textarea name="contingency" rows="2" class="textarea textarea-bordered" bind:value={editing.contingency}></textarea></label>
					<label class="form-control" title="Cuándo se tomó o se aprobó"><span class="label-text text-xs">Fecha de decisión</span><input type="date" name="decided_at" class="input input-bordered input-sm" bind:value={editing.decided_at} /></label>
				{/if}

				<label class="form-control" title="El estado refleja en qué punto está el registro">
					<span class="label-text text-xs">Estado</span>
					<select name="status" class="select select-bordered select-sm" bind:value={editing.status}>
						{#each statusOptions[module] as option}
							<option value={option.value}>{option.label}</option>
						{/each}
					</select>
				</label>

				<div class="grid gap-3 sm:grid-cols-2">
					<label class="form-control" title="Una sola persona responsable de que avance"><span class="label-text text-xs">Dueño</span>
						<select name="owner_id" class="select select-bordered select-sm" bind:value={editing.owner_id}>
							<option value="">Sin dueño</option>
							{#each profiles as profile}
								<option value={profile.id}>{profile.display_name}</option>
							{/each}
						</select>
					</label>
					<label class="form-control" title="Si este registro desbloquea o depende de una tarea"><span class="label-text text-xs">Tarea relacionada</span>
						<select name="task_id" class="select select-bordered select-sm" bind:value={editing.task_id}>
							<option value="">Sin tarea</option>
							{#each tasks as task}
								<option value={task.id}>{task.code} · {task.title}</option>
							{/each}
						</select>
					</label>
				</div>

				<div class="modal-action">
					<button type="button" class="btn btn-ghost" onclick={closeDialog} title="Cerrar sin guardar">Cancelar</button>
					<button type="submit" class="btn btn-primary" title="Guardar el registro">{isNew ? 'Crear' : 'Guardar'}</button>
				</div>
			</form>
		{/if}
	</div>
	<form method="dialog" class="modal-backdrop"><button aria-label="Cerrar">cerrar</button></form>
</dialog>
