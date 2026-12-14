<script lang="ts">
	let { className = '', lines = 2 }: { className?: string; lines?: number } = $props();
</script>

<div class="card border-4 border-transparent bg-base-100 {className}" aria-hidden="true">
	<div class="card-body gap-2 p-3">
		<div class="flex items-center justify-between">
			<div class="skeleton h-4 w-16"></div>
			<div class="skeleton h-4 w-4"></div>
		</div>
		<div class="skeleton h-3 w-11/12"></div>
		{#each Array(lines) as _}
			<div class="skeleton h-3 w-full"></div>
		{/each}
		<div class="flex gap-2 pt-1">
			<div class="skeleton h-4 w-10"></div>
			<div class="skeleton h-4 w-8"></div>
		</div>
	</div>
</div>
