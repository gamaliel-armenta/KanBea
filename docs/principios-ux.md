# Principios UX aplicados en FlowDesk

Esta es la referencia de las decisiones de interacción del proyecto. Los cambios
de esta pasada están en el tablero, el alta de tarjetas y las listas de revisiones
y documentación.

| Principio | Cómo se aplica | Dónde |
|---|---|---|
| Aesthetic-Usability Effect | Superficies limpias, jerarquía clara, componentes DaisyUI consistentes y auditoría de contraste sin violaciones. | `frontend/src/app.css`, todas las vistas |
| Law of Proximity | Campos relacionados dentro de la misma tarjeta o sección; acciones del formulario agrupadas al pie. | Altas y detalles de tarjetas, revisiones y documentos |
| Von Restorff Effect | Una sola acción primaria por vista: «Nueva tarjeta», «Nueva revisión», «Nuevo documento». | Cabeceras de tablero, revisiones y documentación |
| Zeigarnik Effect | Progreso visible: «Avance del equipo», checklist de revisiones y contadores WIP. | Tablero, revisiones |
| Tesler's Law | El sistema absorbe la complejidad: filtros opcionales plegados, valores por defecto y validaciones con mensajes claros. | Tablero, alta de tarjetas |
| Law of Prägnanz | Estados vacíos con una idea, una frase y una acción; menos adornos y más foco. | Columnas del tablero, listas vacías |
| Serial Position Effect | Lo más importante primero: estadísticas en el hero y acciones principales al inicio y al final de los formularios. | Tablero, modales y páginas de alta |
| Progressive Disclosure | Los filtros del tablero viven en un bloque plegable; solo se abren si hay filtros activos o si la persona lo pide. | `frontend/src/routes/(app)/board/+page.svelte` |
| Law of Common Region | Estadísticas, filtros y tarjetas se agrupan en contenedores con borde y fondo propios. | Tarjetas y paneles de toda la app |
| Goal-Gradient Effect | Barra de avance «X de Y cerradas» y barras de checklist que se completan al acercarse al final. | Tablero, revisiones |
| Law of Similarity | Los mismos patrones de etiqueta, selector, botón y badge se repiten en tablero, revisiones y documentación. | Listas y formularios |
| Recognition over Recall | Etiquetas visibles en los filtros de revisiones y documentos; ayudas de tipo y dueño; guía de módulos disponible. | Revisiones, documentación, guía |
| Pareto Principle | Lo que más se usa (tablero, revisiones, documentación) está en primer nivel; métricas, acuerdos y feedback viven bajo «Equipo». | `Navbar.svelte` |
| Occam's Razor | Filtros plegados, una acción primaria por pantalla y menos controles compitiendo por atención. | Tablero y cabeceras |
| Parkinson's Law | Límites WIP, SLA de revisión de 24 h hábiles y fechas compromiso hacen visible el costo de postergar. | Tablero, revisiones, alta de tarjetas |
| Uniform Connectedness | Hero con estadísticas integradas, barra de avance conectada y pestañas de proyecto en un mismo control. | Tablero, proyecto |
| Paradox of the Active User | No hay tutorial obligatorio: la guía es opcional y los valores por defecto permiten crear una tarjeta sin recorrer un onboarding. | Guía de módulos, alta de tarjetas |
| Cognitive Load | Se ocultan los controles secundarios hasta que hacen falta; los formularios están divididos en secciones cortas. | Tablero, revisiones, documentos |
| Default Effect | Al crear una tarjeta el dueño queda preseleccionado con la persona que la crea; tamaño M, tipo frontend y revisión CRN como punto de partida. | `TaskCreateDialog.svelte`, `reviews/new` |
| Peak-End Rule | El cierre de una acción es positivo: toast de éxito con la mascota («Listo: …»), mensajes de error sin regaño y estados vacíos amables. | Tablero, formularios, estados vacíos |

## Criterios de mantenimiento

- Si una pantalla necesita más de una acción primaria, revisar si la segunda puede
  vivir en un menú o en una pestaña secundaria.
- Cualquier filtro nuevo debe ir dentro de un bloque plegable salvo que sea la
  búsqueda principal.
- Los mensajes de error deben decir qué pasó y qué hacer; no usar rojo agresivo
  ni culpar a la persona.
- Las barras de progreso deben calcularse con datos reales y mostrar el conteo
  exacto al lado.
- Un valor por defecto debe ahorrar un paso evidente; si puede inducir a error,
  no se preselecciona.
