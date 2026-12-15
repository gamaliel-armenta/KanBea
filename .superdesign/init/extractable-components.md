# Componentes extraíbles para Superdesign

## Navbar
- Source: `frontend/src/lib/components/Navbar.svelte`
- Category: layout
- Description: Barra superior fija con navegación Operación/Proyecto/Equipo, menú móvil, cuenta y cierre de sesión.
- Extractable props: profileName (string), role (Role | null), pathname (string)
- Hardcoded: logo "F", menús y labels, iconos, clases DaisyUI/Tailwind, título de enlaces

## AppLayout
- Source: `frontend/src/routes/(app)/+layout.svelte`
- Category: layout
- Description: Shell autenticado con Navbar, aviso de perfil y `<main>`.
- Extractable props: data (LayoutProps), children (snippet)
- Hardcoded: layout, botón Reintentar, mascota de error

## TaskCard
- Source: `frontend/src/lib/components/TaskCard.svelte`
- Category: basic
- Description: Tarjeta Kanban con borde grueso, código, título, descripción, badges, bloqueo, PR y fecha.
- Extractable props: task (Task), ownerName (string | null), dragging (boolean), busy (boolean), canEdit (boolean), onOpen/onDragStart/onDragEnd (callbacks)
- Hardcoded: iconos, estilos de badge, textos "Abrir", "Sin dueño", "PR"

## BoardColumn
- Source: `frontend/src/lib/components/BoardColumn.svelte`
- Category: basic
- Description: Columna de tablero con encabezado, contador, límite WIP y slot de tarjetas.
- Extractable props: status/title, tasks, limit, onDrop, onDragOver, children (snippet), canEdit
- Hardcoded: iconos de estado, estilos de columna

## ProjectTabs
- Source: `frontend/src/lib/components/ProjectTabs.svelte`
- Category: basic
- Description: Pestañas horizontal de módulos de proyecto + Guía.
- Extractable props: active (ModuleName | 'guide')
- Hardcoded: orden de módulos, hrefs, labels, icono Info

## Mascot
- Source: `frontend/src/lib/components/Mascot.svelte`
- Category: basic
- Description: Mascota SVG con estados de ánimo y tamaño configurable.
- Extractable props: size (number), mood (string), class
- Hardcoded: SVG, colores de personalidad

## FriendlyNotice
- Source: `frontend/src/lib/components/FriendlyNotice.svelte`
- Category: basic
- Description: Aviso reutilizable de éxito/error/ayuda con detalle y acción opcional.
- Extractable props: tone ("success" | "warning" | "info"), title, detail, details, actionLabel, onAction, children (snippet)
- Hardcoded: iconos, clases semánticas

## Tooltip
- Source: `frontend/src/lib/components/Tooltip.svelte`
- Category: basic
- Description: Tooltip visual accesible basado en texto.
- Extractable props: text (string), children (snippet), placement
- Hardcoded: burbuja y estilos

## SkeletonCard / SkeletonList / SkeletonBoard
- Source: `frontend/src/lib/components/SkeletonCard.svelte`, `SkeletonList.svelte`, `SkeletonBoard.svelte`
- Category: basic
- Description: Estados de carga con bloques animados suaves.
- Extractable props: rows/count/columns/class (según componente)
- Hardcoded: animación pulse, alturas

## KindIcon
- Source: `frontend/src/lib/components/KindIcon.svelte`
- Category: basic
- Description: Icono de Phosphor según tipo de tarjeta (frontend, backend, bug, review, etc.).
- Extractable props: kind, size
- Hardcoded: mapa de iconos/colores

## MarkdownPreview
- Source: `frontend/src/lib/components/MarkdownPreview.svelte`
- Category: basic
- Description: Render de Markdown con marked y DOMPurify.
- Extractable props: source (string)
- Hardcoded: clases `prose-flow`

## TaskCreateDialog / TaskDetailDialog
- Source: `frontend/src/lib/components/TaskCreateDialog.svelte`, `TaskDetailDialog.svelte`
- Category: basic
- Description: Modales nativos de creación y edición de tareas con formularios DaisyUI.
- Extractable props: open, task, owners, onClose, onSaved, canEdit
- Hardcoded: labels, validaciones, botones
