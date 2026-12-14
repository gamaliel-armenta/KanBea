<script lang="ts">
	interface Props {
		size?: number;
		mood?: 'calm' | 'happy' | 'thinking';
		class?: string;
	}

	let { size = 72, mood = 'calm', class: className = '' }: Props = $props();
</script>

<svg
	class={`mascot shrink-0 ${className}`}
	width={size}
	height={size}
	viewBox="0 0 96 96"
	role="img"
	aria-label="Flo, la mascota de FlowDesk"
>
	<ellipse cx="48" cy="87" rx="25" ry="4" fill="currentColor" opacity="0.1" />
	<path
		d="M48 9c17 0 29 12 29 28v14c0 17-12 29-29 29S19 68 19 51V37C19 21 31 9 48 9Z"
		fill="var(--color-primary)"
	/>
	<path
		d="M48 9c1 9 6 14 14 14-2 6-7 9-14 8-7 1-12-2-14-8 8 0 13-5 14-14Z"
		fill="var(--color-warning)"
	/>
	<circle cx="38" cy="43" r="3.4" fill="var(--color-primary-content)" />
	<circle cx="58" cy="43" r="3.4" fill="var(--color-primary-content)" />
	<circle cx="39" cy="44" r="1.5" fill="var(--color-primary)" />
	<circle cx="59" cy="44" r="1.5" fill="var(--color-primary)" />
	<ellipse cx="31" cy="53" rx="4" ry="2.2" fill="var(--color-accent)" opacity="0.55" />
	<ellipse cx="65" cy="53" rx="4" ry="2.2" fill="var(--color-accent)" opacity="0.55" />
	{#if mood === 'happy'}
		<path d="M40 57c3 5 13 5 16 0" fill="none" stroke="var(--color-primary-content)" stroke-width="2.6" stroke-linecap="round" />
	{:else if mood === 'thinking'}
		<circle cx="48" cy="59" r="2.4" fill="var(--color-primary-content)" />
	{:else}
		<path d="M43 59c2 2 8 2 10 0" fill="none" stroke="var(--color-primary-content)" stroke-width="2.4" stroke-linecap="round" />
	{/if}
</svg>
