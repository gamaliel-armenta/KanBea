<script lang="ts">
	import {
		BugIcon,
		CodeIcon,
		DatabaseIcon,
		FlaskIcon,
		PaletteIcon,
		ShieldCheckIcon,
		SquaresFourIcon,
		WrenchIcon,
		FileTextIcon
	} from 'phosphor-svelte';
	import type { TaskKind } from '#lib/types';

	let { kind, size = 14 }: { kind: TaskKind; size?: number } = $props();

	const icons = {
		frontend: PaletteIcon,
		backend: CodeIcon,
		bug: BugIcon,
		docs: FileTextIcon,
		ops: WrenchIcon,
		qa: FlaskIcon,
		ux: SquaresFourIcon,
		security: ShieldCheckIcon,
		data: DatabaseIcon
	};

	const Icon = $derived(icons[kind] ?? SquaresFourIcon);
</script>

<Icon size={size} weight="duotone" aria-hidden="true" />
