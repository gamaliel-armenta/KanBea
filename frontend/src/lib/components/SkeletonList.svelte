<script lang="ts">
	let { rows = 3 }: { rows?: number } = $props();
</script>

<div class="grid gap-3" role="status" aria-label="Cargando contenido">
	{#each Array(rows) as _}
		<div class="card border-4 border-transparent bg-base-100">
			<div class="card-body gap-2 p-4">
				<div class="flex flex-wrap items-center justify-between gap-2">
					<div class="skeleton h-4 w-20"></div>
					<div class="skeleton h-4 w-24"></div>
				</div>
				<div class="skeleton h-3 w-2/3"></div>
				<div class="skeleton h-3 w-1/2"></div>
			</div>
		</div>
	{/each}
	<span class="sr-only">Cargando…</span>
</div>
