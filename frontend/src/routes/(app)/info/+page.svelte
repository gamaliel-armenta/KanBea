<script lang="ts">
	import {
		BooksIcon,
		ChartBarIcon,
		ChatTextIcon,
		GitPullRequestIcon,
		KanbanIcon,
		ListChecksIcon,
		ScalesIcon,
		UsersThreeIcon,
		WarningIcon
	} from 'phosphor-svelte';

	type Field = {
		name: string;
		helper: string;
		example: string;
	};

	type ModuleInfo = {
		id: string;
		title: string;
		section: string;
		icon: typeof KanbanIcon;
		summary: string;
		when: string;
		fields: Field[];
		steps: string[];
		example: string;
		rules: string[];
	};

	const modules: ModuleInfo[] = [
		{
			id: 'tablero',
			title: 'Tablero',
			section: 'Operación',
			icon: KanbanIcon,
			summary: 'El flujo de trabajo del equipo, de la idea a la evidencia.',
			when: 'Úsalo para cualquier trabajo que el equipo vaya a ejecutar: desarrollo, revisión, documentación, bugs o infraestructura.',
			fields: [
				{ name: 'Título', helper: 'Acción concreta y verificable. Empieza con un verbo.', example: 'Implementar endpoint de login con tests' },
				{ name: 'Descripción', helper: 'Contexto, alcance y lo que queda fuera. Si necesitas más de un párrafo, probablemente sean dos tarjetas.', example: 'POST /auth/login con Supabase; validar email, contraseña y devolver 400/401 sin filtrar si el correo existe. No incluye recuperación de contraseña.' },
				{ name: 'Criterios de aceptación', helper: 'Lista de comprobaciones observables. Cada una debe poder responderse Sí o No.', example: 'Devuelve 200 y sesión con credenciales correctas\nDevuelve 400/401 con credenciales incorrectas\nTiene test unitario y de integración' },
				{ name: 'Dueño único', helper: 'Una persona responsable de moverla hasta Hecho. El resto colabora, no «comparte» la responsabilidad.', example: 'Desarrollador' },
				{ name: 'Tipo y tamaño', helper: 'El tipo define el prefijo del ID (FT, BK, BUG, RXP, DOC…). El tamaño es S (1-2 h), M (medio día) o L (más de un día; divídelo si puedes).', example: 'BK · M' },
				{ name: 'Fecha compromiso', helper: 'Fecha realista y acordada, no una aspiración. Si no hay fecha, déjala vacía y no la inventes.', example: '15/12/2026' },
				{ name: 'Dependencias y bloqueo', helper: 'Si algo la frena, escribe el motivo y desde cuándo está bloqueada. La tarjeta queda marcada como bloqueada.', example: 'Esperando contrato OpenAPI de FT-001' },
				{ name: 'Evidencia y PR', helper: 'Enlace al PR, commit, captura, reporte o prueba de que el criterio se cumple.', example: 'https://github.com/equipo/flowdesk/pull/14' }
			],
			steps: [
				'Crea la tarjeta en Bandeja con título, descripción, criterios y dueño.',
				'Muévela a Listo solo cuando los criterios y el dueño estén definidos.',
				'Mueve a En curso cuando la persona empiece. Respeta el WIP por persona.',
				'Si se bloquea, registra el motivo. Si termina el trabajo, envíala a En revisión con PR o evidencia.',
				'Solo pasa a Hecho cuando se cumple la Definición de Terminado y hay evidencia enlazada.'
			],
			example: 'Título: Implementar endpoint de login con tests\nTipo: BK\nCriterios: 200 con sesión; 400/401 sin filtrar si el correo existe; tests unitarios e integración\nDueño: Desarrollador\nEvidencia: PR #14 y captura de test en verde',
			rules: [
				'Una tarjeta, un dueño. Si dos personas deben trabajar a la vez, crea dos tarjetas y enlázalas.',
				'No muevas a Hecho sin PR o evidencia; el sistema lo valida.',
				'Un bloqueo no es una columna final: es un estado con motivo y fecha de inicio.'
			]
		},
		{
			id: 'revisiones',
			title: 'Revisiones por par',
			section: 'Operación',
			icon: GitPullRequestIcon,
			summary: 'La cola de revisión del equipo: checklist, observaciones y resultado.',
			when: 'Úsala cuando alguien pida revisión de un documento, requisito, PR, prototipo o caso de prueba. El código sigue viviendo en GitHub; aquí queda la decisión y su evidencia.',
			fields: [
				{ name: 'Artefacto revisado', helper: 'Nombre corto de lo que se revisa. Incluye el ID del objeto si existe.', example: 'CRN de facturación · HU-023 · PR #41' },
				{ name: 'Tarjeta relacionada', helper: 'Enlace a la tarjeta del tablero. Si no existe, revisa si deberías crearla antes.', example: 'FT-001 · Documentar API de reservas' },
				{ name: 'Revisor', helper: 'La persona que hará la revisión. No debe ser el mismo autor.', example: 'Desarrollador' },
				{ name: 'Tipo de revisión', helper: 'Elige la familia correcta: CRN (reglas de negocio), HU (historia), ECU/MCU (casos de uso), casos de prueba, prototipo, EIU o código.', example: 'CRN · Reglas de negocio' },
				{ name: 'Complejidad (0–100)', helper: 'Estimación de esfuerzo/riesgo de la revisión, no una calificación del autor.', example: '17' },
				{ name: 'PR o enlace de referencia', helper: 'URL del PR, rama, documento o evidencia. Si no aplica, indica el medio por el que se revisa.', example: 'https://github.com/equipo/flowdesk/pull/14' },
				{ name: 'Notas para el revisor', helper: 'Qué mirar primero, riesgos, decisiones pendientes o contexto que no está en el artefacto.', example: 'Revisar primero el contrato de /auth/login y el manejo de errores.' },
				{ name: 'Checklist', helper: 'Marca cada punto como Sí, No o N/A y escribe una observación cuando sea necesario. No dejes puntos en blanco al cerrar.', example: 'Sí · criterios claros\nNo · falta prueba de integración' },
				{ name: 'Resultado', helper: 'Aceptada o rechazada. Si rechazas, indica en las notas qué falta para volver a revisar.', example: 'Rechazada: falta test de integración' }
			],
			steps: [
				'Crea la revisión con el artefacto, la tarjeta relacionada y el revisor.',
				'El autor carga el enlace y las notas para el revisor.',
				'El revisor completa el checklist y escribe observaciones concretas.',
				'Marca Aceptada o Rechazada. Si es rechazada, el autor corrige y vuelve a solicitar.',
				'Cierra la revisión y actualiza la tarjeta relacionada.'
			],
			example: 'RXP-001 · Documentar API de reservas en OpenAPI\nTipo: CRN\nRevisor: Desarrollador\nChecklist: 8 de 8 evaluados, 0 observaciones abiertas\nResultado: Aceptada',
			rules: [
				'El revisor no puede ser la misma persona que solicita.',
				'Una revisión no reemplaza la conversación: la decisión queda escrita y con evidencia.',
				'Si un punto no aplica, marca N/A; no lo dejes vacío.'
			]
		},
		{
			id: 'documentacion',
			title: 'Documentación',
			section: 'Operación',
			icon: BooksIcon,
			summary: 'La memoria del equipo: ADR, runbooks, charter, decisiones y riesgos.',
			when: 'Úsala cuando una decisión, un procedimiento o un acuerdo deba sobrevivir a la memoria de las personas. Para notas rápidas usa Acuerdos o Decisiones.',
			fields: [
				{ name: 'Tipo', helper: 'ADR (decisión de arquitectura), runbook (procedimiento operativo), charter (acuerdo base del equipo), decision o risk.', example: 'ADR' },
				{ name: 'Título', helper: 'Describe el tema, no el documento. Empieza con ADR-0001 si es una decisión de arquitectura.', example: 'ADR-0001: Monorepo, Supabase y backend C#' },
				{ name: 'Estado', helper: 'Borrador mientras se discute; Activo cuando se adopta; Archivado cuando se reemplaza.', example: 'Activo' },
				{ name: 'Contenido Markdown', helper: 'Escribe con encabezados: Contexto, Decisión, Alternativas, Consecuencias y Seguimiento. Incluye enlaces y fechas.', example: '## Contexto\nEquipo de 2...\n## Decisión\nMonorepo...\n## Consecuencias\n...' }
			],
			steps: [
				'Elige el tipo y escribe un título que se entienda sin abrir el documento.',
				'Redacta el contexto: qué problema o restricción obliga a decidir.',
				'Escribe la decisión en presente y las alternativas que se descartaron.',
				'Cierra con consecuencias, riesgos y siguientes pasos.',
				'Enlaza el documento desde la tarjeta, la decisión o la revisión que lo originó.'
			],
			example: 'ADR-0001: Monorepo, Supabase y backend C#\nEstado: Activo\nContexto: Equipo de 2, costo $0/mes.\nDecisión: Monorepo con frontend SvelteKit y backend ASP.NET Core.\nConsecuencias: una sola persona mantiene el despliegue; documentar credenciales.',
			rules: [
				'Un documento activo no se reescribe para cambiar la historia: crea una decisión nueva que lo reemplace.',
				'Los runbooks se escriben para ejecutarse bajo presión: pasos numerados y comandos copiables.',
				'No guardes secretos, contraseñas ni tokens en Documentación.'
			]
		},
		{
			id: 'requisitos',
			title: 'Requisitos',
			section: 'Proyecto',
			icon: ListChecksIcon,
			summary: 'Historias de usuario con criterios de aceptación y trazabilidad hacia tareas.',
			when: 'Úsalo cuando aparezca una necesidad nueva, antes de convertirla en tarjeta de trabajo. Una necesidad aprobada se convierte en una o más tarjetas.',
			fields: [
				{ name: 'Título', helper: 'Un resumen corto de la necesidad. Debe entenderse sin leer el resto.', example: 'Exportar el tablero a CSV' },
				{ name: 'Como (rol)', helper: 'Quién necesita esto: lead, desarrollador, practicante, patrón o cliente.', example: 'Como lead del equipo' },
				{ name: 'Quiero (necesidad)', helper: 'Qué necesita hacer o conseguir esa persona.', example: 'quiero exportar las tarjetas a CSV' },
				{ name: 'Para (beneficio)', helper: 'Qué cambia para esa persona o para el equipo cuando lo consigue.', example: 'para revisar el avance sin abrir la aplicación' },
				{ name: 'Criterios de aceptación', helper: 'Uno por línea. Cada criterio debe ser observable y verificable.', example: 'La exportación incluye ID, título, estado y dueño\nRespeta los filtros activos\nSi falla, muestra un aviso claro' },
				{ name: 'Prioridad y tamaño', helper: 'Alta/Media/Baja y S/M/L. La prioridad se acuerda en el planning, no se inventa al crear.', example: 'Media · M' },
				{ name: 'Estado', helper: 'Backlog, Analizando, Aprobado, En progreso, Hecho o Rechazado. Un requisito rechazado se conserva con su motivo.', example: 'Aprobado' },
				{ name: 'Dueño y tarea relacionada', helper: 'Quién lo defiende y qué tarjeta del tablero lo ejecuta. Si está aprobado y no tiene tarea, créala.', example: 'Gamaliel (lead) · FT-006' }
			],
			steps: [
				'Escribe la historia en formato Como / Quiero / Para.',
				'Redacta criterios de aceptación que respondan Sí o No.',
				'Prioriza y asigna un dueño antes de aprobar.',
				'Cuando se apruebe, crea o enlaza la tarjeta de trabajo.',
				'Actualiza el estado cuando la tarea avance o termine.'
			],
			example: 'HU-002 · Exportar el tablero a CSV\nComo lead del equipo, quiero exportar las tarjetas a CSV para revisar el avance sin abrir la aplicación.\nCriterios: incluye ID, título, estado y dueño; respeta filtros; aviso claro si falla.\nEstado: Aprobado · Tarea: FT-006',
			rules: [
				'Un requisito no es una tarea: primero describe la necesidad, después el trabajo.',
				'Si un requisito tiene más de 5–7 criterios, divídelo.',
				'No borres un requisito rechazado; deja el motivo para no repetir la discusión.'
			]
		},
		{
			id: 'riesgos',
			title: 'Riesgos',
			section: 'Proyecto',
			icon: WarningIcon,
			summary: 'Matriz de probabilidad e impacto, mitigación y contingencia.',
			when: 'Úsalo cuando detectes una dependencia, una suposición frágil o algo que pueda impedir que el equipo entregue. Un riesgo no es un bug confirmado.',
			fields: [
				{ name: 'Título', helper: 'El riesgo en una frase: causa y efecto.', example: 'Dependencia de un servicio externo sin SLA' },
				{ name: 'Descripción', helper: 'Qué puede pasar, por qué y qué impacto tendría.', example: 'La API de correo puede fallar o cambiar; si pasa, no llegan los enlaces de acceso.' },
				{ name: 'Probabilidad e impacto', helper: 'Valores de 0 a 10. La magnitud se calcula como probabilidad × impacto.', example: 'Probabilidad 4 · Impacto 8 · Magnitud 32' },
				{ name: 'Mitigación', helper: 'Qué haces antes de que ocurra para reducir probabilidad o impacto.', example: 'Usar un proveedor con reintentos y monitorear el primer envío.' },
				{ name: 'Contingencia', helper: 'Qué harás si el riesgo ocurre de todos modos.', example: 'Tener un enlace de acceso alternativo y avisar al equipo por WhatsApp.' },
				{ name: 'Estado y dueño', helper: 'Abierto, Mitigando o Cerrado. El dueño vigila el riesgo y actualiza el estado.', example: 'Mitigando · Desarrollador' },
				{ name: 'Tarea relacionada', helper: 'La tarjeta que ejecuta la mitigación o contingencia, si existe.', example: 'BK-004' }
			],
			steps: [
				'Escribe el riesgo como causa → evento → consecuencia.',
				'Estima probabilidad e impacto; la magnitud se calcula.',
				'Define una mitigación concreta y, si aplica, una contingencia.',
				'Asigna dueño y, si hay trabajo, crea o enlaza una tarjeta.',
				'Revisa los riesgos abiertos en el planning semanal.'
			],
			example: 'RSK-001 · Dependencia de un servicio externo sin SLA\nProbabilidad 4, impacto 8, magnitud 32.\nMitigación: reintentos y monitoreo del primer envío.\nContingencia: enlace alternativo y aviso al equipo.\nEstado: Mitigando · Dueño: Desarrollador',
			rules: [
				'No elimines un riesgo que se materializó: ciérralo y documenta qué pasó.',
				'Si siempre está abierto y nunca cambia, no es un riesgo: es una tarea o un acuerdo.',
				'Un riesgo alto necesita una tarjeta concreta, no solo una nota.'
			]
		},
		{
			id: 'decisiones',
			title: 'Decisiones',
			section: 'Proyecto',
			icon: ScalesIcon,
			summary: 'Contexto, alternativas y justificación de cada decisión relevante.',
			when: 'Úsala cuando una decisión afecte el diseño, el alcance o el trabajo de más de una persona. Para charlas pequeñas basta un Acuerdo.',
			fields: [
				{ name: 'Título', helper: 'La decisión en una frase.', example: 'Usar Supabase Auth para el acceso' },
				{ name: 'Contexto', helper: 'Qué situación obliga a decidir y qué restricciones aplican.', example: 'Equipo de 2; necesitamos autenticación sin mantener servidor propio.' },
				{ name: 'Alternativas', helper: 'Opciones consideradas con ventajas y costos. No hace falta que sean exhaustivas, sí honestas.', example: 'Auth propia: más control, más riesgo de seguridad.\nSupabase Auth: lista para usar, dependencia del proveedor.' },
				{ name: 'Decisión', helper: 'Qué se eligió, en presente y sin ambigüedad.', example: 'Usar Supabase Auth con enlaces mágicos.' },
				{ name: 'Justificación', helper: 'Por qué esa opción y no las otras. Conecta con el contexto.', example: 'Reduce superficie de seguridad y tiempo de mantenimiento; el equipo ya usa Supabase.' },
				{ name: 'Consecuencias y riesgos', helper: 'Qué se gana, qué se pierde, qué queda pendiente y qué se hará si falla.', example: 'Dependemos del correo; si falla, no hay acceso. Mitigación: enlace alternativo.' },
				{ name: 'Estado y fecha', helper: 'Propuesta, Aceptada, Rechazada o Reemplazada. La fecha es la de la decisión.', example: 'Aceptada · 12/12/2026' },
				{ name: 'Dueño y tarea', helper: 'Quién la mantiene y qué tarjeta la ejecuta.', example: 'Gamaliel (lead) · SEC-001' }
			],
			steps: [
				'Describe el contexto antes de proponer la solución.',
				'Anota al menos dos alternativas con su costo.',
				'Escribe la decisión y la razón principal.',
				'Registra consecuencias, riesgos y seguimiento.',
				'Marca Aceptada cuando el equipo lo confirme y reemplaza la anterior si aplica.'
			],
			example: 'DEC-001 · Usar Supabase Auth para el acceso\nContexto: equipo de 2, sin servidor de auth propio.\nAlternativas: auth propia vs Supabase Auth.\nDecisión: Supabase Auth con enlaces mágicos.\nEstado: Aceptada · 12/12/2026',
			rules: [
				'Una decisión reemplazada no se borra: se marca Reemplazada y se enlaza la nueva.',
				'Si no hubo alternativas reales, dilo; no inventes comparaciones.',
				'Las decisiones aceptadas se revisan cuando cambia el contexto, no por inercia.'
			]
		},
		{
			id: 'metricas',
			title: 'Métricas',
			section: 'Equipo',
			icon: ChartBarIcon,
			summary: 'Flujo agregado del tablero, sin horas de conexión ni ranking de personas.',
			when: 'Úsala en el planning o en la reunión quincenal para decidir qué ajustar. Mide el sistema, no a las personas.',
			fields: [
				{ name: 'Throughput', helper: 'Tarjetas cerradas por semana. Sirve para ver capacidad real, no para comparar personas.', example: '5 tarjetas cerradas en las últimas 8 semanas' },
				{ name: 'Cycle time', helper: 'Tiempo desde que una tarjeta empieza hasta que se cierra. Promedio y mediana; la mediana es más resistente a valores atípicos.', example: 'Promedio 48 h · mediana 48 h' },
				{ name: 'Bloqueos abiertos', helper: 'Tarjetas bloqueadas, motivo y antigüedad. La más antigua es la que más urge destrabar.', example: 'FT-004 · 2 días' },
				{ name: 'SLA de revisión', helper: 'Porcentaje de revisiones respondidas en 24 h hábiles y promedio de espera. No mide velocidad de código, mide la cola de revisión.', example: '100 % · 24 h promedio' },
				{ name: 'WIP en curso', helper: 'Tarjetas en En curso por persona y por el equipo, contra el límite acordado.', example: 'Gamaliel 1/2 · Desarrollador 1/1' }
			],
			steps: [
				'Revisa la página antes del planning semanal.',
				'Anota el bloqueo más antiguo y el WIP que se salió del límite.',
				'Pregunta «¿qué regla o cuello de botella lo explica?», no «¿quién lo hizo mal?».',
				'Acuerden un solo experimento para la semana siguiente.',
				'En la reunión quincenal compara la tendencia, no un solo dato.'
			],
			example: 'Lectura: 1 tarjeta bloqueada hace 2 días y WIP de En curso 1/3.\nAcción: el lead revisa el bloqueo; no se abre trabajo nuevo hasta liberar la cola.',
			rules: [
				'No uses estas métricas para evaluar desempeño individual.',
				'No midas horas de conexión ni actividad: el sistema no las registra.',
				'Si un dato no existe, dilo; no lo sustituyas por cero.'
			]
		},
		{
			id: 'acuerdos',
			title: 'Acuerdos',
			section: 'Equipo',
			icon: UsersThreeIcon,
			summary: 'Reglas escritas antes de la discusión, revisadas en el planning.',
			when: 'Úsala cuando el equipo decida cómo trabajar: WIP, revisión, publicación, definición de terminado o cualquier regla que evite repetir una conversación.',
			fields: [
				{ name: 'Acuerdo', helper: 'Regla concreta, en una frase y en presente. Debe poder cumplirse o incumplirse.', example: 'Una tarjeta en curso por persona, dos en total.' },
				{ name: 'Categoría', helper: 'WIP, Definición de terminado, SLA de revisión, Publicación u Otro. Ayuda a encontrarlo y agruparlo.', example: 'WIP' },
				{ name: 'Fijar arriba', helper: 'Los acuerdos fijados se muestran en el tablero y en el planning. Fija solo los que el equipo revisa de verdad.', example: 'Activado' }
			],
			steps: [
				'Escribe el acuerdo con una acción observable, no como deseo.',
				'Elige la categoría y decide si debe quedar fijado.',
				'Léelo en el planning y comprueba si se cumple o se necesita cambiar.',
				'Si cambia, edítalo; si ya no aplica, archívalo.'
			],
			example: 'WIP máximo: 1 tarjeta en curso por persona (2 en total).\nNinguna tarjeta pasa a Hecho sin PR o evidencia enlazada.',
			rules: [
				'Un acuerdo no es una orden: se propone, se discute y se escribe con fecha.',
				'Si se incumple, revisa si la regla era realista antes de culpar a la persona.',
				'No dejes acuerdos duplicados: edítalos en lugar de crear otro casi igual.'
			]
		},
		{
			id: 'feedback',
			title: 'Feedback SBI',
			section: 'Equipo',
			icon: ChatTextIcon,
			summary: 'Feedback privado con estructura Situación, Conducta e Impacto.',
			when: 'Úsalo después de un hecho concreto para compartir una observación o acordar un cambio. No es un chat, no es un lugar para desahogarse y no lo lee el patrón.',
			fields: [
				{ name: 'Para', helper: 'La persona que recibirá el feedback. Debe ser parte del equipo; no te envíes feedback a ti mismo.', example: 'Desarrollador' },
				{ name: 'Situación', helper: 'Cuándo y dónde ocurrió, sin interpretar ni juzgar.', example: 'En el planning del lunes' },
				{ name: 'Conducta', helper: 'Lo que hiciste, dejaste de hacer o se observó. Descriptivo y concreto, sin etiquetas de personalidad.', example: 'Reasignaste mi tarjeta sin preguntar y sin dejar el motivo escrito.' },
				{ name: 'Impacto', helper: 'El efecto real en el trabajo, el flujo o el equipo.', example: 'Perdí el contexto y tuve que rehacer el análisis.' }
			],
			steps: [
				'Elige a la persona y escribe la situación con fecha y contexto.',
				'Describe la conducta observable; si no puedes verla, todavía no es feedback.',
				'Escribe el impacto concreto en el trabajo o el flujo.',
				'Relee: ¿estás describiendo un hecho o una etiqueta? Ajusta.',
				'Guárdalo. El feedback queda privado entre emisor y receptor.'
			],
			example: 'SITUACIÓN: En el planning del lunes.\nCONDUCTA: Reasignaste mi tarjeta sin preguntar y sin dejar el motivo escrito.\nIMPACTO: Perdí el contexto y tuve que rehacer el análisis.',
			rules: [
				'Hechos, no etiquetas: «llegó 20 minutos tarde» y no «es irresponsable».',
				'No lo uses para acumular quejas ni para evaluar desempeño.',
				'El feedback es privado: no se comparte con el patrón ni con terceros.'
			]
		}
	];

	let query = $state('');

	const acronyms = [
		{ code: 'FT', meaning: 'Frontend', scope: 'Tipo de tarjeta' },
		{ code: 'BK', meaning: 'Backend', scope: 'Tipo de tarjeta' },
		{ code: 'BUG', meaning: 'Defecto reportado', scope: 'Tipo de tarjeta' },
		{ code: 'RXP', meaning: 'Revisión por par', scope: 'Revisiones' },
		{ code: 'DOC', meaning: 'Documentación', scope: 'Tipo de tarjeta' },
		{ code: 'OPS', meaning: 'Operación e infraestructura', scope: 'Tipo de tarjeta' },
		{ code: 'QA', meaning: 'Aseguramiento de calidad y pruebas', scope: 'Tipo de tarjeta' },
		{ code: 'UX', meaning: 'Experiencia de usuario', scope: 'Tipo de tarjeta' },
		{ code: 'SEC', meaning: 'Seguridad', scope: 'Tipo de tarjeta' },
		{ code: 'DATA', meaning: 'Datos y persistencia', scope: 'Tipo de tarjeta' },
		{ code: 'WIP', meaning: 'Work in Progress · trabajo en curso', scope: 'Límite por persona' },
		{ code: 'DoD', meaning: 'Definition of Done · Definición de Terminado', scope: 'Regla para cerrar' },
		{ code: 'SBI', meaning: 'Situación, Conducta e Impacto', scope: 'Feedback' },
		{ code: 'ADR', meaning: 'Architecture Decision Record · decisión de arquitectura', scope: 'Documentación' },
		{ code: 'SLA', meaning: 'Service Level Agreement · tiempo acordado de respuesta', scope: 'Revisiones' },
		{ code: 'PR', meaning: 'Pull Request · propuesta de cambio en Git', scope: 'Tablero y revisiones' },
		{ code: 'RLS', meaning: 'Row Level Security · seguridad por fila', scope: 'Supabase' },
		{ code: 'API', meaning: 'Interfaz de programación de aplicaciones', scope: 'Backend' },
		{ code: 'CRN', meaning: 'Criterios y reglas de negocio', scope: 'Checklist de revisión' },
		{ code: 'HU', meaning: 'Historia de usuario', scope: 'Requisitos y revisiones' },
		{ code: 'ECU', meaning: 'Especificación de casos de uso', scope: 'Checklist de revisión' },
		{ code: 'MCU', meaning: 'Modelo de casos de uso', scope: 'Checklist de revisión' },
		{ code: 'EIU', meaning: 'Especificación de interacción de usuario', scope: 'Checklist de revisión' }
	];

	const filtered = $derived(
		modules.filter((module) => {
			if (!query.trim()) return true;
			const text = [module.title, module.summary, module.when, ...module.fields.flatMap((field) => [field.name, field.helper, field.example])]
				.join(' ')
				.toLowerCase();
			return text.includes(query.trim().toLowerCase());
		})
	);
</script>

<svelte:head>
	<title>Información de módulos · KanBea</title>
</svelte:head>

<section class="atlas-hero px-5 py-5 sm:px-7">
	<div class="flex flex-wrap items-end justify-between gap-4">
		<div>
			<h1 class="font-display text-3xl tracking-tight sm:text-4xl">
				Información de módulos
			</h1>
			<p class="mt-2 max-w-3xl text-sm leading-relaxed text-base-content/75">
				Qué guarda cada apartado, cuándo usarlo y exactamente qué escribir en cada campo. Un módulo
				por pregunta: si no sabes dónde va algo, empieza por la pregunta que intentas responder.
			</p>
		</div>
	</div>
</section>

<div class="mt-4 grid gap-4 lg:grid-cols-[15rem_minmax(0,1fr)]">
	<aside class="h-fit rounded border border-base-300 bg-base-100 p-3 lg:sticky lg:top-20">
		<label class="block">
			<span class="mb-1 block text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/70">
				Buscar en la información
			</span>
			<input
				type="search"
				bind:value={query}
				placeholder="Ej.: evidencias, ciclo, revisor…"
				class="input input-bordered input-sm w-full bg-base-100"
				aria-label="Buscar en la información de módulos"
			/>
		</label>
		<nav aria-label="Secciones de información" class="mt-3 grid gap-1">
			<a href="#siglas" class="flex items-center gap-2 rounded px-2.5 py-2 text-sm text-base-content/80 hover:bg-base-200 hover:text-primary">
				<BooksIcon size={15} class="shrink-0" />
				<span>Siglas</span>
			</a>
			{#each modules as module}
				{@const ModuleIcon = module.icon}
				<a
					href={`#${module.id}`}
					class="flex items-center gap-2 rounded px-2.5 py-2 text-sm text-base-content/80 hover:bg-base-200 hover:text-primary"
				>
					<ModuleIcon size={15} class="shrink-0" />
					<span>{module.title}</span>
				</a>
			{/each}
		</nav>
		<p class="mt-3 border-t border-base-200 px-2 pt-3 text-[11px] leading-relaxed text-base-content/70">
			La guía es orientativa. Los campos obligatorios los valida cada formulario y las reglas del
			equipo viven en Acuerdos.
		</p>
	</aside>

	<div class="space-y-4">
		<section id="siglas" class="scroll-mt-24 rounded border border-base-300 bg-base-100">
			<header class="border-b border-base-200 px-4 py-3 sm:px-5">
				<h2 class="font-display text-2xl tracking-tight">Siglas</h2>
				<p class="mt-1 text-sm text-base-content/75">
					Lo que significan las abreviaturas que aparecen en el tablero, las revisiones y la documentación.
				</p>
			</header>
			<dl class="grid gap-x-6 gap-y-3 p-4 sm:grid-cols-2 sm:p-5 lg:grid-cols-3">
				{#each acronyms as item}
					<div class="border-b border-base-200 pb-2">
						<dt class="font-mono text-xs font-semibold text-primary">{item.code}</dt>
						<dd class="mt-0.5 text-sm text-base-content/85">{item.meaning}</dd>
						<dd class="mt-0.5 text-[11px] text-base-content/60">{item.scope}</dd>
					</div>
				{/each}
			</dl>
		</section>

		{#each filtered as module (module.id)}
			{@const ModuleIcon = module.icon}
			<section
				id={module.id}
				class="scroll-mt-24 rounded border border-base-300 bg-base-100"
			>
				<header class="flex flex-wrap items-start justify-between gap-3 border-b border-base-200 px-4 py-3 sm:px-5">
					<div class="flex items-start gap-3">
						<div class="grid h-9 w-9 shrink-0 place-items-center rounded border border-base-300 bg-base-200 text-primary">
							<ModuleIcon size={18} />
						</div>
						<div>
							<p class="text-[10px] font-semibold uppercase tracking-[0.16em] text-base-content/70">
								{module.section}
							</p>
							<h2 class="font-display text-2xl tracking-tight text-base-content">{module.title}</h2>
							<p class="mt-0.5 text-sm text-base-content/75">{module.summary}</p>
						</div>
					</div>
				</header>

				<div class="grid gap-4 px-4 py-4 sm:px-5 lg:grid-cols-[1fr_1fr]">
					<div>
						<h3 class="text-[11px] font-semibold uppercase tracking-[0.14em] text-primary">
							Cuándo usarlo
						</h3>
						<p class="mt-1.5 text-sm leading-relaxed text-base-content/80">{module.when}</p>

						<h3 class="mt-5 text-[11px] font-semibold uppercase tracking-[0.14em] text-primary">
							Cómo llenarlo
						</h3>
						<ol class="mt-2 space-y-2 text-sm leading-relaxed text-base-content/80">
							{#each module.steps as step, index}
								<li class="flex gap-2">
									<span class="mt-0.5 grid h-5 w-5 shrink-0 place-items-center rounded border border-base-300 bg-base-200 text-[10px] font-semibold text-base-content/75">
										{index + 1}
									</span>
									<span>{step}</span>
								</li>
							{/each}
						</ol>
					</div>

					<div class="space-y-4">
						<div class="rounded border border-base-300 bg-base-200/60 p-3">
							<h3 class="text-[11px] font-semibold uppercase tracking-[0.14em] text-primary">
								Ejemplo completo
							</h3>
							<p class="mt-1.5 whitespace-pre-line text-sm leading-relaxed text-base-content/80">
								{module.example}
							</p>
						</div>
						<div>
							<h3 class="text-[11px] font-semibold uppercase tracking-[0.14em] text-primary">
								Reglas para que funcione
							</h3>
							<ul class="mt-2 space-y-2 text-sm leading-relaxed text-base-content/80">
								{#each module.rules as rule}
									<li class="flex gap-2">
										<span class="mt-[7px] h-1.5 w-1.5 shrink-0 rounded bg-accent"></span>
										<span>{rule}</span>
									</li>
								{/each}
							</ul>
						</div>
					</div>
				</div>

				<div class="border-t border-base-200 px-4 pb-4 pt-3 sm:px-5">
					<h3 class="text-[11px] font-semibold uppercase tracking-[0.14em] text-primary">
						Campos, qué escribir y ejemplo
					</h3>
					<div class="mt-2 overflow-x-auto">
						<table class="table table-sm w-full">
							<thead>
								<tr class="border-base-300 text-[10px] uppercase tracking-[0.1em] text-base-content/65">
									<th class="w-44">Campo</th>
									<th>Qué escribir</th>
									<th class="w-64">Ejemplo</th>
								</tr>
							</thead>
							<tbody>
								{#each module.fields as field}
									<tr class="border-base-200 align-top">
										<th class="font-semibold text-base-content">{field.name}</th>
										<td class="text-base-content/80">{field.helper}</td>
										<td class="whitespace-pre-line text-sm text-base-content/70">{field.example}</td>
									</tr>
								{/each}
							</tbody>
						</table>
					</div>
				</div>
			</section>
		{/each}

		{#if filtered.length === 0}
			<div class="rounded border border-base-300 bg-base-100 p-8 text-center">
				<p class="font-display text-xl text-base-content">Sin resultados en la guía</p>
				<p class="mt-1 text-sm text-base-content/70">
					Prueba con «requisito», «evidencia», «revisor» o borra la búsqueda.
				</p>
			</div>
		{/if}
	</div>
</div>
