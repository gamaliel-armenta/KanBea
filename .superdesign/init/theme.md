# Tema y tokens

## Resumen compacto

- **Framework visual:** DaisyUI 5.8.3 con tema propio `flowdesk` (`data-theme="flowdesk"`, modo oscuro). Tailwind CSS 4.3.5 con `@theme`.
- **Tipografía:** `Alata` (Google Fonts) para todo; `--font-display` = Alata.
- **Paleta:** base-100 `#18314f`, base-200 `#132a44`, base-300 `#0d2036`, texto `#f4f1ff`; primary `#89023e`; secondary `#18314f`; accent `#ffbe0b`; neutral `#0b1d31`; info `#8338ec`; success `#04a777`; warning `#ffbe0b`; error `#89023e`.
- **Radios:** selector `0.5rem`, field `0.65rem`, box `1rem`. **Borde:** 1px. **Profundidad:** 0. **Ruido:** 0.
- **Fondo:** gradientes radiales suaves con primary/secondary sobre `#18314f`; sin neones.
- **Movimiento:** `--ease-out-soft`, `--ease-in-out-soft`; keyframes `rise-in`, `fade-in`, `scale-in`, `slide-in-right`; clases `animate-rise/fade/scale`, `stagger`, `card-lift`, `panel-glow`; respeta `prefers-reduced-motion`.
- **Componentes utilitarios:** `.form-control`, `.prose-flow` para Markdown.
- **Breakpoints Tailwind estándar** (sm 640, md 768, lg 1024, xl 1280, 2xl 1536).

## Fuente cruda: `frontend/src/app.css`

```css
@import 'tailwindcss';

@plugin 'daisyui' {
	themes: false;
	logs: false;
}

/*
 * Tema FlowDesk: espacio profundo con acentos vibrantes.
 * Amber gold #ffbe0b · Jungle green #04a777 · Dark raspberry #89023e
 * Blue violet #8338ec · Deep space blue #18314f.
 */
@plugin 'daisyui/theme' {
	name: 'flowdesk';
	default: true;
	prefersdark: true;
	color-scheme: dark;

	--color-base-100: #18314f;
	--color-base-200: #132a44;
	--color-base-300: #0d2036;
	--color-base-content: #f4f1ff;

	--color-primary: #89023e;
	--color-primary-content: #fff5f8;
	--color-secondary: #18314f;
	--color-secondary-content: #f4f1ff;
	--color-accent: #ffbe0b;
	--color-accent-content: #1b2234;

	--color-neutral: #0b1d31;
	--color-neutral-content: #eef2ff;

	--color-info: #8338ec;
	--color-info-content: #ffffff;
	--color-success: #04a777;
	--color-success-content: #04251d;
	--color-warning: #ffbe0b;
	--color-warning-content: #1b2234;
	--color-error: #89023e;
	--color-error-content: #fff5f8;

	--radius-selector: 0.5rem;
	--radius-field: 0.65rem;
	--radius-box: 1rem;
	--size-selector: 0.25rem;
	--size-field: 0.25rem;
	--border: 1px;
	--depth: 0;
	--noise: 0;
}

@theme {
	--font-sans: 'Alata', ui-sans-serif, system-ui, -apple-system, 'Segoe UI', sans-serif;
	--font-display: 'Alata', ui-sans-serif, system-ui, sans-serif;
}

:root {
	--ease-out-soft: cubic-bezier(0.22, 1, 0.36, 1);
	--ease-in-out-soft: cubic-bezier(0.65, 0, 0.35, 1);
}

@layer base {
	html {
		scroll-behavior: smooth;
	}

	body {
		min-height: 100dvh;
		background-color: var(--color-base-100);
		background-image:
			radial-gradient(
				70rem 36rem at 110% -10%,
				color-mix(in oklab, var(--color-secondary) 11%, transparent),
				transparent 60%
			),
			radial-gradient(
				50rem 30rem at -10% 110%,
				color-mix(in oklab, var(--color-primary) 8%, transparent),
				transparent 60%
			);
		background-attachment: fixed;
		@apply text-base-content antialiased;
	}

	:focus-visible {
		outline: 2px solid var(--color-accent);
		outline-offset: 3px;
	}

	::selection {
		background: color-mix(in oklab, var(--color-accent) 30%, transparent);
		color: var(--color-base-content);
	}

	* {
		scrollbar-width: thin;
		scrollbar-color: color-mix(in oklab, var(--color-primary) 35%, transparent) transparent;
	}
}

@layer components {
	.font-display {
		font-family: var(--font-display);
	}

	@keyframes rise-in {
		from {
			opacity: 0;
			transform: translateY(14px);
		}
		to {
			opacity: 1;
			transform: translateY(0);
		}
	}

	@keyframes fade-in {
		from {
			opacity: 0;
		}
		to {
			opacity: 1;
		}
	}

	@keyframes scale-in {
		from {
			opacity: 0;
			transform: scale(0.97);
		}
		to {
			opacity: 1;
			transform: scale(1);
		}
	}

	@keyframes slide-in-right {
		from {
			opacity: 0;
			transform: translateX(12px);
		}
		to {
			opacity: 1;
			transform: translateX(0);
		}
	}

	.animate-rise {
		animation: rise-in 0.6s var(--ease-out-soft) both;
	}

	.animate-fade {
		animation: fade-in 0.45s var(--ease-out-soft) both;
	}

	.animate-scale {
		animation: scale-in 0.35s var(--ease-out-soft) both;
	}

	.stagger > * {
		animation: rise-in 0.55s var(--ease-out-soft) both;
	}

	.stagger > *:nth-child(1) {
		animation-delay: 40ms;
	}
	.stagger > *:nth-child(2) {
		animation-delay: 80ms;
	}
	.stagger > *:nth-child(3) {
		animation-delay: 120ms;
	}
	.stagger > *:nth-child(4) {
		animation-delay: 160ms;
	}
	.stagger > *:nth-child(5) {
		animation-delay: 200ms;
	}
	.stagger > *:nth-child(6) {
		animation-delay: 240ms;
	}
	.stagger > *:nth-child(7) {
		animation-delay: 280ms;
	}
	.stagger > *:nth-child(8) {
		animation-delay: 320ms;
	}
	.stagger > *:nth-child(9) {
		animation-delay: 360ms;
	}
	.stagger > *:nth-child(10) {
		animation-delay: 400ms;
	}
	.stagger > *:nth-child(11) {
		animation-delay: 440ms;
	}
	.stagger > *:nth-child(12) {
		animation-delay: 480ms;
	}

	.card-lift {
		transition:
			transform 0.28s var(--ease-in-out-soft),
			box-shadow 0.28s var(--ease-in-out-soft),
			border-color 0.28s var(--ease-in-out-soft);
	}

	.card-lift:hover {
		transform: translateY(-3px);
		box-shadow: 0 18px 38px -24px color-mix(in oklab, var(--color-primary) 65%, transparent);
	}

	.panel-glow {
		position: relative;
		isolation: isolate;
	}

	.panel-glow::before {
		content: '';
		position: absolute;
		inset: 0;
		z-index: -1;
		border-radius: inherit;
		background: linear-gradient(
			135deg,
			color-mix(in oklab, var(--color-primary) 8%, transparent),
			transparent 55%
		);
		pointer-events: none;
	}

	.prose-flow {
		color: var(--color-base-content);
		font-size: 0.875rem;
		line-height: 1.75;
	}
	.prose-flow > * + * {
		margin-top: 0.85rem;
	}
	.prose-flow h1,
	.prose-flow h2,
	.prose-flow h3 {
		font-family: var(--font-display);
		font-weight: 400;
		letter-spacing: -0.01em;
		line-height: 1.2;
		color: var(--color-primary);
	}
	.prose-flow h1 {
		font-size: 1.65rem;
		margin-top: 0;
	}
	.prose-flow h2 {
		font-size: 1.25rem;
		margin-top: 1.6rem;
	}
	.prose-flow h3 {
		font-size: 1.05rem;
		margin-top: 1.3rem;
	}
	.prose-flow p,
	.prose-flow li {
		color: color-mix(in oklab, var(--color-base-content) 82%, transparent);
	}
	.prose-flow ul,
	.prose-flow ol {
		padding-left: 1.25rem;
	}
	.prose-flow ul {
		list-style: disc;
	}
	.prose-flow ol {
		list-style: decimal;
	}
	.prose-flow li + li {
		margin-top: 0.25rem;
	}
	.prose-flow a {
		color: var(--color-accent);
		text-decoration: underline;
		text-underline-offset: 2px;
	}
	.prose-flow strong {
		color: var(--color-base-content);
		font-weight: 600;
	}
	.prose-flow code {
		border-radius: 0.35rem;
		background: var(--color-base-200);
		padding: 0.1rem 0.3rem;
		font-size: 0.8em;
	}
	.prose-flow pre {
		overflow-x: auto;
		border-radius: 0.75rem;
		background: var(--color-neutral);
		padding: 0.85rem 1rem;
		color: var(--color-neutral-content);
	}
	.prose-flow pre code {
		background: transparent;
		padding: 0;
		color: inherit;
	}
	.prose-flow blockquote {
		border-left: 3px solid var(--color-accent);
		background: var(--color-base-200);
		padding: 0.5rem 0.85rem;
		color: color-mix(in oklab, var(--color-base-content) 75%, transparent);
	}
	.prose-flow table {
		width: 100%;
		border-collapse: collapse;
		font-size: 0.8rem;
	}
	.prose-flow th,
	.prose-flow td {
		border: 1px solid var(--color-base-300);
		padding: 0.4rem 0.55rem;
		text-align: left;
	}
	.prose-flow th {
		background: var(--color-base-200);
		font-weight: 600;
	}
	.prose-flow hr {
		border-color: var(--color-base-300);
	}
}

@media (prefers-reduced-motion: reduce) {
	*,
	*::before,
	*::after {
		animation-duration: 0.01ms !important;
		animation-iteration-count: 1 !important;
		transition-duration: 0.01ms !important;
		scroll-behavior: auto !important;
	}
}

@layer components {
	.form-control {
		display: flex;
		flex-direction: column;
		gap: 0.35rem;
		width: 100%;
	}

	.form-control > .label-text {
		display: block;
		font-size: 0.75rem;
		line-height: 1.2;
		color: color-mix(in oklab, var(--color-base-content) 62%, transparent);
	}

	.form-control > .input,
	.form-control > .select,
	.form-control > .textarea {
		width: 100%;
	}
}

```

## Fuente cruda: `frontend/src/app.html`

```html
<!doctype html>
<html lang="es" data-theme="flowdesk">
	<head>
		<meta charset="utf-8" />
		<meta name="viewport" content="width=device-width, initial-scale=1" />
		<meta name="text-scale" content="scale" />
		<meta name="theme-color" content="#18314f" />
		<meta name="description" content="FlowDesk: tablero, revisiones y acuerdos del equipo." />
		<link rel="icon" href="%sveltekit.assets%/favicon.svg" />
		<link rel="preconnect" href="https://fonts.googleapis.com" />
		<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin="anonymous" />
		<link
			href="https://fonts.googleapis.com/css2?family=Alata&display=swap"
			rel="stylesheet"
		/>
		%sveltekit.head%
	</head>
	<body data-sveltekit-preload-data="hover">
		<div style="display: contents">%sveltekit.body%</div>
	</body>
</html>

```
