<script lang="ts">
	import Mascot from './Mascot.svelte';

	interface Props {
		title?: string;
		message: string;
		detail?: string | null;
		tone?: 'warning' | 'info' | 'success';
		compact?: boolean;
	}

	let {
		title = 'Algo no salió como esperábamos',
		message,
		detail = null,
		tone = 'warning',
		compact = false
	}: Props = $props();

	const toneClass = $derived(
		tone === 'success' ? 'alert-success' : tone === 'info' ? 'alert-info' : 'alert-warning'
	);
</script>

<div
	role={tone === 'warning' ? 'alert' : 'status'}
	class={`alert ${toneClass} items-start gap-3 text-sm ${compact ? 'alert-sm' : ''}`}
>
	{#if !compact}
		<Mascot size={42} mood="thinking" class="mt-0.5 text-base-content" />
	{/if}
	<div class="min-w-0">
		<p class="font-semibold">{title}</p>
		<p class="mt-0.5 text-current/80">{message}</p>
		{#if detail}
			<details class="mt-2 text-xs text-current/70">
				<summary class="cursor-pointer select-none">Ver detalle técnico</summary>
				<p class="mt-1 break-words font-mono">{detail}</p>
			</details>
		{/if}
	</div>
</div>
