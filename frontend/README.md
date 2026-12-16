# KanBea · frontend

Este directorio contiene la app SvelteKit 3 de KanBea. La documentación de instalación, variables de entorno, despliegue y verificación está en el [README raíz](../README.md).

Comandos:

```bash
npm install --include=dev   # obligatorio si NODE_ENV=production u omit=dev
npm run dev
npm run check
npm run build
```

El despliegue a Netlify se hace con la integración Git: en Netlify usa base directory `frontend`, build command `npm run build` y publish directory `build`; el `netlify.toml` de la raíz ya deja esos valores configurados. El adaptador `@sveltejs/adapter-netlify` genera los assets en `build/` y las funciones SSR en `.netlify/v1/functions/`. Configura solo las variables `PUBLIC_SUPABASE_URL`, `PUBLIC_SUPABASE_PUBLISHABLE_KEY` y `PUBLIC_API_URL` en el panel de Netlify.

La configuración de SvelteKit 3 vive en `vite.config.ts`; no hay `svelte.config.js`. Los imports internos usan `#lib/*` y las variables públicas se declaran en `src/env.ts`.
