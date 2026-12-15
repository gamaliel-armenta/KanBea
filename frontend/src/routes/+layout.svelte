<script lang="ts">
	import '../app.css';
	import InstantTooltip from '#lib/components/InstantTooltip.svelte';
	import type { LayoutProps } from './$types';

	let { children }: LayoutProps = $props();
</script>

{@render children()}
<InstantTooltip />
