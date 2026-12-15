# FlowDesk — Design System

## Producto
FlowDesk es una aplicación web interna de Scrumban para un equipo pequeño de desarrollo (lead + desarrollador/practicante + vista de patrón). Reemplaza un tablero físico y añade revisiones por par, documentación, métricas de flujo, acuerdos y feedback SBI privado. Principio rector: **rendición de cuentas por acuerdos, evidencias y flujo; nunca vigilancia de horas ni comparación individual de productividad**. Todo el texto de UI está en español.

## Páginas clave
- `/login`: acceso con magic link o contraseña (solo desarrollo); pantalla de dos paneles con marca y mascota.
- `/board`: tablero Kanban de 6 columnas (Bandeja, Listo, En curso, Bloqueado, En revisión, Hecho), drag & drop, filtros, WIP por persona, realtime y diálogos de tarea.
- `/reviews` + `/reviews/new` + `/reviews/[id]`: cola de revisiones por par, plantillas Excel de checklist y resultado.
- `/docs` + `/docs/new` + `/docs/[id]`: biblioteca Markdown (ADR, runbook, charter, decisión, riesgo, otro).
- `/project/[module]`: requisitos, riesgos y decisiones; `/project/guide`: guía de módulos.
- `/metrics`: cuatro métricas de flujo y una gráfica de throughput.
- `/agreements`: acuerdos del equipo fijados y categorizados.
- `/feedback`: feedback SBI privado recibido/enviado.

## Identidad visual
- **Modo:** oscuro. Tema DaisyUI propio `flowdesk` en `frontend/src/app.css` (`data-theme="flowdesk"`).
- **Lienzo:** `base-100 #18314F`, `base-200 #132A44`, `base-300 #0D2036`, texto `base-content #F4F1FF`; fondo con gradientes radiales muy suaves en primary/secondary. Sin neones.
- **Primario:** `#89023E` (dark raspberry); texto `#FFF5F8`. Navbar, acciones principales, pestaña activa, foco de marca.
- **Secundario:** `#18314F` (deep space blue); texto `#F4F1FF`.
- **Acento:** `#FFBE0B` (amber gold); texto `#1B2234`.
- **Semánticos:** success `#04A777`; info `#8338EC`; warning `#FFBE0B`; error `#89023E`. Los errores se comunican con UX writing amable y tono warning/terracota; evitar alarmas rojas.
- **Neutral:** `#0B1D31`; texto `#EEF2FF`.
- **Tipografía:** Alata (Google Fonts) para todo; títulos con `font-display`; tamaños de UI 10–14px, títulos de página 36–48px; sin fuentes decorativas serif.
- **Radios:** selector 0.5rem, field 0.65rem, box 1rem. **Borde:** 1px en controles; tarjetas del tablero con borde de 4px (`border-4 border-base-300`). **Profundidad:** 0, sin sombras duras.
- **Iconos:** Phosphor Icons (`phosphor-svelte`), tamaño 12–20; trazo regular o fill cuando está activo. No usar emojis como iconos de producto.
- **Mascota:** mascota FlowDesk en SVG (cabeza redonda oscura con destello dorado, ojos claros, sonrisa); estados de ánimo como `happy`, `thinking`, `sleepy`; puede aparecer junto a estados vacíos, login y avisos.
- **Movimiento:** curvas `--ease-out-soft` y `--ease-in-out-soft`; `rise-in`, `fade-in`, `scale-in`, `slide-in-right`; clases `animate-rise`, `animate-fade`, `animate-scale`, `stagger`, `card-lift`, `panel-glow`. Respetar `prefers-reduced-motion`. Evitar animaciones bruscas y sonidos automáticos.

## Shell y layout
- Navbar fija superior (`sticky top-0 z-40`) en `bg-primary` con texto claro; logo "F" + FlowDesk + "Scrumban interno"; navegación Operación (Tablero, Revisiones, Documentación), Proyecto (Requisitos, Riesgos, Decisiones, Guía) y Equipo (Métricas, Acuerdos, Feedback SBI); cuenta a la derecha con iniciales y rol; menú móvil colapsable; enlaces de salto al contenido; tooltips en cada sección.
- Contenedor principal `max-w-[110rem]` centrado; padding 4/6/8; encabezado de página tipo hero oscuro con chip de sección, título grande, subtítulo y acciones a la derecha.
- Tarjetas y paneles con bordes suaves, radios grandes y fondo base; tarjetas del tablero con borde de 4px (como se pidió).
- Tablero de 6 columnas en una fila cuando cabe; Modo "Todas en fila" / "En bloques"; layout responsive; columnas con encabezado, icono, contador y límite WIP; zona de drop con borde punteado.
- Tabs de proyecto con DaisyUI `tabs tabs-box`, activas en `bg-primary text-primary-content`; la tab Guía explica los módulos y cómo se conectan.

## Componentes compartidos
- `Navbar`, `TaskCard`, `BoardColumn`, `ProjectTabs`, `Mascot`, `FriendlyNotice`, `Tooltip`, `SkeletonCard/List/Board`, `KindIcon`, `MarkdownPreview`, diálogos de tarea.
- Formularios DaisyUI: `input`, `select`, `textarea`, `checkbox`, `btn`; labels en 12px; foco visible con outline accent; estados vacíos con mascota + copy amable + CTA.
- Los IDs de tarjetas: `FT-XXX` frontend, `BK-XXX` backend, `BUG-XXX` bugs, `RXP-XXX` revisiones, `DOC-XXX`, `HU-XXX` requisitos, `RSK-XXX` riesgos, `DEC-XXX` decisiones.

## Tono de voz
- Español claro, directo y humano; frases cortas; sin jerga innecesaria. Preferir "No pudimos cargar tu perfil" en lugar de mensajes técnicos o alarmantes. Los detalles técnicos van en un `details` opcional. Evitar el rojo como primera reacción; usar warning/terracota con una acción clara. La interfaz debe sentirse tranquila, ordenada y predecible, con baja carga sensorial.

## Restricciones de producto
- Sin chat interno, sin editor WYSIWYG, sin revisión inline de código, sin permisos granulares más allá de roles, sin analytics animadas ni notificaciones push.
- Accesibilidad AA, navegación por teclado, foco visible, textos alternativos, tooltips, `prefers-reduced-motion`.
- Optimizado para desktop/laptop; mobile-friendly. No mostrar horas de conexión ni comparaciones individuales de productividad.

## Stack de referencia
SvelteKit 3 + Svelte 5 (runes) + TypeScript 6 + Tailwind CSS 4 + DaisyUI 5 + Phosphor Icons; backend ASP.NET Core 8; Supabase. El diseño debe respetar los tokens y componentes existentes de `frontend/src/app.css` y `frontend/src/lib/components/`.
