<script lang="ts">
	import type { Snippet } from 'svelte';

	interface Props {
		text: string;
		position?: 'top' | 'bottom' | 'left' | 'right';
		class?: string;
		children: Snippet;
	}

	let {
		text,
		position = 'bottom',
		class: className = '',
		children
	}: Props = $props();
</script>

<span class={`tooltip tooltip-${position} ${className}`} data-tip={text}>
	{@render children()}
</span>
