<script lang="ts">
	import { InfoIcon } from 'phosphor-svelte';
	import { MODULE_META, PROJECT_MODULES, type ModuleName } from '#lib/project/modules';

	let { active }: { active: ModuleName | 'guide' } = $props();
</script>

<div class="tabs tabs-box w-fit max-w-full flex-wrap gap-1 border border-base-300 bg-base-200 p-1" role="tablist" aria-label="Módulos del proyecto">
	{#each PROJECT_MODULES as item}
		<a
			role="tab"
			href={`/project/${item}`}
			aria-selected={active === item}
			aria-current={active === item ? 'page' : undefined}
			title={MODULE_META[item].description}
			class="tab gap-1.5 rounded-lg px-3 py-1.5 text-xs font-medium {active === item
				? 'tab-active bg-primary text-primary-content'
				: 'hover:bg-base-100'}"
		>
			{MODULE_META[item].label}
		</a>
	{/each}
	<a
		role="tab"
		href="/project/guide"
		aria-selected={active === 'guide'}
		aria-current={active === 'guide' ? 'page' : undefined}
		title="Explicación breve de cada módulo y de cómo se conectan"
		class="tab gap-1.5 rounded-lg px-3 py-1.5 text-xs font-medium {active === 'guide'
			? 'tab-active bg-primary text-primary-content'
			: 'hover:bg-base-100'}"
	>
		<InfoIcon size={14} />
		Guía
	</a>
</div>
