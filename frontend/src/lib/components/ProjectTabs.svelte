<script lang="ts">
	import { MODULE_META, PROJECT_MODULES, type ModuleName } from '#lib/project/modules';

	let { active }: { active: ModuleName } = $props();
</script>

<div class="tabs tabs-box w-fit max-w-full flex-wrap gap-1 border border-base-300 bg-base-200 p-1" role="tablist" aria-label="Módulos del proyecto">
	{#each PROJECT_MODULES as item}
		<a
			role="tab"
			href={`/project/${item}`}
			aria-selected={active === item}
			aria-current={active === item ? 'page' : undefined}
			class="tab gap-1.5 rounded-lg px-3 py-1.5 text-xs font-medium {active === item
				? 'tab-active bg-primary text-primary-content'
				: 'hover:bg-base-100'}"
		>
			{MODULE_META[item].label}
		</a>
	{/each}
</div>
