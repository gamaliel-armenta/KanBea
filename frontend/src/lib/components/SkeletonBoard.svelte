<script lang="ts">
	import SkeletonCard from '#lib/components/SkeletonCard.svelte';
</script>

<div class="grid min-w-[1180px] grid-cols-6 gap-3" aria-hidden="true">
	{#each Array(6) as _}
		<section class="rounded-2xl border-4 border-transparent bg-base-200/45 p-2">
			<div class="flex items-center gap-2 px-1 py-2">
				<div class="skeleton h-7 w-7 rounded-lg"></div>
				<div class="min-w-0 flex-1">
					<div class="skeleton h-3 w-20"></div>
					<div class="skeleton mt-1 h-2 w-28"></div>
				</div>
				<div class="skeleton h-5 w-8"></div>
			</div>
			<div class="mt-2 space-y-2">
				{#each Array(2) as _}
					<SkeletonCard />
				{/each}
			</div>
		</section>
	{/each}
</div>
