# FlowDesk · frontend

Este directorio contiene la app SvelteKit 3 de FlowDesk. La documentación de instalación, variables de entorno, despliegue y verificación está en el [README raíz](../README.md).

Comandos:

```bash
npm install --include=dev   # obligatorio si NODE_ENV=production u omit=dev
npm run dev
npm run check
npm run build
```

La configuración de SvelteKit 3 vive en `vite.config.ts`; no hay `svelte.config.js`. Los imports internos usan `#lib/*` y las variables públicas se declaran en `src/env.ts`.
