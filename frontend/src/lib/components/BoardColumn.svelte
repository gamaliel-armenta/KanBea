<script lang="ts">
	import {
		CheckCircleIcon,
		CircleNotchIcon,
		ClockIcon,
		HourglassIcon,
		ListChecksIcon,
		TrayIcon,
		WarningIcon
	} from 'phosphor-svelte';
	import TaskCard from '#lib/components/TaskCard.svelte';
	import type { BoardColumnId, Task } from '#lib/types';

	let {
		title,
		hint,
		status,
		tasks,
		accent,
		ownerName,
		limit = null,
		draggingId = null,
		canEdit = false,
		busyId = null,
		onOpen,
		onDrop,
		onDragStart,
		onDragEnd
	}: {
		title: string;
		hint: string;
		status: BoardColumnId;
		tasks: Task[];
		accent: string;
		ownerName: (ownerId: string | null) => string | null;
		limit?: number | null;
		draggingId?: string | null;
		canEdit?: boolean;
		busyId?: string | null;
		onOpen: (task: Task) => void;
		onDrop: (taskId: string, status: BoardColumnId) => void;
		onDragStart: (taskId: string) => void;
		onDragEnd: () => void;
	} = $props();

	let dragOver = $state(false);

	const Icon = $derived(
		status === 'pending'
			? HourglassIcon
			: status === 'backlog'
			? TrayIcon
			: status === 'ready'
				? ListChecksIcon
				: status === 'in_progress'
					? CircleNotchIcon
					: status === 'blocked'
						? WarningIcon
						: status === 'in_review'
							? ClockIcon
							: CheckCircleIcon
	);

	function handleDragOver(event: DragEvent) {
		if (!canEdit) return;
		event.preventDefault();
		if (event.dataTransfer) event.dataTransfer.dropEffect = 'move';
		dragOver = true;
	}

	function handleDrop(event: DragEvent) {
		event.preventDefault();
		dragOver = false;
		const taskId = event.dataTransfer?.getData('text/plain');
		if (taskId) onDrop(taskId, status);
	}
</script>

<section
	class="flex min-h-0 min-w-0 flex-col rounded-2xl border-4 bg-base-200/45 transition-all duration-300 ease-in-out {dragOver
		? 'border-dashed border-primary bg-primary/5'
		: 'border-base-300'}"
	aria-label={`Columna ${title}`}
	ondragover={handleDragOver}
	ondragleave={() => (dragOver = false)}
	ondrop={handleDrop}
>
	<header class="flex items-start justify-between gap-2 border-b border-base-300/60 px-3 py-2.5">
		<div class="flex min-w-0 items-start gap-2">
			<span class="mt-0.5 grid h-7 w-7 shrink-0 place-items-center rounded-lg bg-base-100/80 text-base-content/70">
				<Icon size={15} weight="duotone" />
			</span>
			<span class="mt-2 h-1.5 w-1.5 shrink-0 rounded-full {accent}" aria-hidden="true"></span>
			<div class="min-w-0">
				<div class="flex items-center gap-1.5">
					<h2 class="truncate text-[13px] font-semibold text-base-content">{title}</h2>
					<span class="badge badge-sm h-5 border-base-300 bg-base-100/80 px-1.5 font-mono text-[10px]">
						{tasks.length}{limit ? `/${limit}` : ''}
					</span>
				</div>
				<p class="mt-0.5 truncate text-[10px] text-base-content/70">{hint}</p>
			</div>
		</div>
	</header>

	<div class="stagger flex max-h-[calc(100dvh-23rem)] flex-1 flex-col gap-2 overflow-y-auto p-2">
		{#if tasks.length === 0}
			<p
				class="grid min-h-24 place-items-center rounded-xl border-2 border-dashed border-base-300 px-2 py-6 text-center text-[11px] text-base-content/70"
			>
				Sin tarjetas
			</p>
		{:else}
			{#each tasks as task (task.id)}
				<TaskCard
					{task}
					ownerName={ownerName(task.owner_id)}
					dragging={draggingId === task.id}
					busy={busyId === task.id}
					{canEdit}
					onOpen={() => onOpen(task)}
					onDragStart={() => onDragStart(task.id)}
					onDragEnd={onDragEnd}
				/>
			{/each}
		{/if}
	</div>
</section>
