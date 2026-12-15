/**
 * Genera supabase/elena_cards.sql a partir de las tarjetas Kanban derivadas
 * del documento ELENA (Control de solicitudes y cambios).
 *
 * Uso: node scripts/generate-elena-cards.mjs
 */
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';

const cards = [
	{
		title: 'ELENA · 001 Dashboard: estados de flota y duración del ralentí',
		kind: 'backend',
		size: 'L',
		description:
			'Aplicar la Solicitud 001: cuatro estados excluyentes por unidad (En movimiento, Estacionadas, Ralentí, Inactivas) con velocidad GPS e ignición, transiciones documentadas y cálculo de duración del ralentí.',
		criteria: [
			'En movimiento inicia con velocidad GPS válida > 4 km/h; un alto breve con ignición encendida no cambia el estado y cancela el temporizador al reanudar.',
			'Ralentí se confirma tras 5 minutos continuos a 0 km/h con ignición encendida (con minutos GPS válidos) y suma los 5 minutos iniciales.',
			'Avance confirmado o ignición apagada a 0 km/h cierran el ralentí; se guardan primer cero válido, hora de confirmación y cierre.',
			'Inactiva se activa al superar 5 minutos sin tramas y excluye del ralentí el intervalo sin datos; al volver a reportar se reevalúa el estado.',
			'Las cuatro tarjetas del dashboard son excluyentes y muestran los conteos de la unidad seleccionada.'
		]
	},
	{
		title: 'ELENA · 002 Tabla de Eventos: agrupación por periodos y reproducción',
		kind: 'frontend',
		size: 'L',
		description:
			'Aplicar la Solicitud 002: agrupar periodos continuos en movimiento, estacionada, ralentí e inactiva en un solo registro por periodo, con duración acumulada y reproducción del tramo en el mapa.',
		criteria: [
			'Un solo evento por periodo continuo en movimiento; los altos breves mantienen el evento abierto y el ralentí cierra el movimiento e inicia su propio registro.',
			'Un solo registro por periodo Estacionada y uno por periodo Ralentí, con inicio, confirmación y cierre; otro periodo posterior genera un registro nuevo.',
			'Un solo registro por interrupción Inactiva, con tiempo sin tramas y hora de confirmación separados de Estacionada y Ralentí.',
			'La tarjeta muestra unidad, inicio, duración, km, litros estimados o «Sin dato», y geocerca o dirección cuando aplica.',
			'Al tocar una tarjeta se abre el mapa con el intervalo del evento listo para reproducir; casos de la Hilux de 10:00 a 11:00 y ralentí 11:00/11:05 cumplidos.'
		]
	},
	{
		title: 'ELENA · 003 Dashboard: separar Estacionada de Inactiva',
		kind: 'backend',
		size: 'M',
		description:
			'Aplicar la Solicitud 003: separar Estacionada de Inactiva usando el umbral de más de 5 minutos sin tramas y conservar la conectividad separada del estado operativo.',
		criteria: [
			'Una unidad con ignición apagada y velocidad 0 se muestra Estacionada mientras reporta; si deja de reportar más de 5 minutos pasa a Inactiva.',
			'La unidad Inactiva que vuelve a transmitir a 0 km/h con ignición encendida pasa a Estacionada e inicia un temporizador nuevo de ralentí.',
			'El tiempo sin datos no se suma al ralentí y la salida de Inactiva vuelve a evaluar el estado con la primera trama válida.',
			'El dashboard muestra el estado de conexión de forma independiente del estado operativo.'
		]
	},
	{
		title: 'ELENA · 004 Tabla de Eventos: diseño compacto, popup y estándar visual',
		kind: 'frontend',
		size: 'L',
		description:
			'Aplicar la Solicitud 004: filas compactas con última dirección recibida, popup de detalle con telemetría y reproducción, y el estándar visual de las cinco familias y 31 tipos de eventos.',
		criteria: [
			'La fila compacta muestra estado y unidad en la misma línea, seguida de duración/distancia/consumo estimado, y en movimiento una tercera línea con la última dirección recibida del tramo.',
			'En movimiento la dirección se actualiza mientras el evento está abierto y se conserva al cerrar; sin dirección se muestra «Dirección no disponible».',
			'Al tocar la fila se abre el popup de detalle con duración, distancia, consumo, velocidades, origen/destino o última ubicación, mapa, reproducción, evidencia y Street View.',
			'Los 31 tipos usan tarjetas de ancho completo agrupadas por familia, con icono en etiqueta de color, unidad, fecha/hora o periodo, métrica principal y ubicación cuando aplica.',
			'El listado conserva su altura al abrir el detalle y los textos largos se ajustan en pantallas pequeñas.'
		]
	},
	{
		title: 'ELENA · 005 Encabezado de la unidad seleccionada',
		kind: 'frontend',
		size: 'L',
		description:
			'Aplicar la Solicitud 005: encabezado de la unidad seleccionada con nombre, última trama, ubicación, ignición, estado operativo, velocidad, odómetros y calidad del dato.',
		criteria: [
			'El nombre de la unidad tiene línea propia y mayor jerarquía; debajo se muestran última trama y ubicación reciente (geocerca o dirección).',
			'Se muestra ignición Encendida/Apagada con icono de motor delineado; el estado operativo va debajo y la velocidad actual a la derecha.',
			'El indicador de conexión usa verde hasta 5:00 (con pulso cada 2 s), rojo fijo de 5:01 a 10:00 y gris después de 10:00 o sin tramas; la hora solo cambia con telemetría válida.',
			'Odómetros Viaje, Día y Total aparecen en una fila compacta; Viaje se inicia con el primer movimiento confirmado y cierra con ignición apagada; Día se corta a las 00:00 local.',
			'Los valores sin lectura válida se muestran como «Sin dato» y, fuera de línea, como últimos datos reportados.'
		]
	},
	{
		title: 'ELENA · 006 Tarjeta de nivel actual de combustible',
		kind: 'frontend',
		size: 'M',
		description:
			'Aplicar la Solicitud 006: tarjeta compacta con litros estimados, porcentaje, barra de nivel, periodo evaluado, cargas y gasto, con detalle desplegable y Trace Dot para la cuenta autorizada.',
		criteria: [
			'El resumen muestra unidad, litros estimados, porcentaje una sola vez y barra; debajo, periodo evaluado, número de cargas con suma de litros y gasto del mismo periodo.',
			'«Ver detalle» abre el panel con nivel inicial, litros extraídos y cada carga con litros, fecha, hora local con segundos y dirección; la dirección abre el mapa si hay coordenadas.',
			'Los conteos, litros y gasto corresponden a la misma unidad y periodo; los faltantes se muestran como «Sin dato» o «Ubicación no disponible», nunca como cero.',
			'El punto gris azulado de 4 px junto al porcentaje aparece solo para la cuenta de Alberto Valdez cuando hay súper dato y muestra fecha/hora con segundos en Hermosillo.'
		]
	},
	{
		title: 'ELENA · 007 Tarjeta de rendimiento y eventos semanales',
		kind: 'data',
		size: 'L',
		description:
			'Aplicar la Solicitud 007: tarjeta de rendimiento km/L con kilómetros, litros, ralentí de hoy, mejor día de la semana anterior y clasificación frente a la mediana de cuatro semanas.',
		criteria: [
			'El cálculo diario se evalúa cada 10 km con al menos 50 % de distancia con combustible válido; si falla o el día queda bajo 10 km se conserva el último cálculo válido.',
			'La tarjeta muestra km/L, km, litros, ralentí de hoy (solo tiempo confirmado) y mejor rendimiento del día de la semana anterior cerrada o «Sin dato».',
			'La clasificación usa la mediana de las últimas cuatro semanas válidas: Bajo (< -10 %), Normal (±10 %) y Óptimo (> +10 %); sin historial suficiente muestra «Sin referencia».',
			'El cierre semanal registra un resultado por unidad y semana como Rendimiento bajo, normal u óptimo y lo muestra en la familia Rendimiento semanal.',
			'Los colores del número y estado diario son #16804A para Normal, #EE4444 para Bajo y #23C55E para Óptimo.'
		]
	},
	{
		title: 'ELENA · 008 Tarjeta de batería y alternador',
		kind: 'data',
		size: 'L',
		description:
			'Aplicar la Solicitud 008: tarjeta de batería con voltaje en reposo, caída nocturna, antigüedad, alternador y clasificación por umbrales de 12 V y banco de 24 V.',
		criteria: [
			'Se muestra voltaje válido en reposo con fecha/hora, caída nocturna con periodo y horas, antigüedad desde instalación y voltaje del alternador con última lectura y último arranque.',
			'En 12 V: En rango 12.40–12.90; Carga baja 12.20–<12.40; Revisar antes de salir <12.20 sostenido. En 24 V: 25.00–25.80, 24.40–<25.00 y <24.40 respectivamente.',
			'El alternador se evalúa con motor en marcha: 12 V en rango 13.50–14.80, bajo <13.50, alto >14.80; 24 V en rango 27.00–29.60, bajo <27.00, alto >29.60.',
			'Los estados Vigilar, Carga baja y Revisar antes de salir muestran el motivo; Sin datos recientes o Sin lectura válida en reposo se muestran en gris con la última lectura válida.',
			'La tabla de eventos de batería incluye los seis tipos documentados con voltaje, motivo, hora y ubicación disponible.'
		]
	},
	{
		title: 'ELENA · 009 Popups de eventos: resumen, trayectos y evidencias',
		kind: 'frontend',
		size: 'L',
		description:
			'Aplicar la Solicitud 009: popup de evento con encabezado, resumen, trayectos con mapa y reproducción, alertas del trayecto, Street View y Evidencia como sección independiente.',
		criteria: [
			'El popup muestra en orden: encabezado, resumen, Trayectos (mapa y reproducción), Alertas del trayecto, Street View y Evidencia debajo de Street View.',
			'El resumen incluye unidad, fecha, estado, inicio, fin, duración, distancia, consumo estimado y velocidades promedio/máxima/mínima; los faltantes se muestran como «Sin dato».',
			'El mapa dibuja los puntos GPS válidos del intervalo, marca Inicio/Fin y muestra hora, dirección y coordenadas; en curso muestra Última ubicación y en cortes de GPS indica «Parcial».',
			'Alertas del trayecto reutiliza las tarjetas del evento de la misma unidad dentro del intervalo; el filtro Tipo actualiza tarjetas y marcadores y al seleccionar una alerta se posiciona el mapa.',
			'Street View corresponde al punto seleccionado y el video de la alerta se muestra en Evidencia cuando está disponible.'
		]
	},
	{
		title: 'ELENA · 010 Dashboard principal: resumen ejecutivo y rediseño',
		kind: 'frontend',
		size: 'L',
		description:
			'Aplicar la Actualización 010: rediseño del dashboard principal con estado de flota, Requiere atención, mapa, resumen del día y lista de unidades, sin Eventos recientes.',
		criteria: [
			'En escritorio mapa y alertas van lado a lado; debajo se muestran los indicadores y la tabla de unidades; el historial no desplaza el mapa hacia el final.',
			'Las tarjetas de estado y Requiere atención filtran la lista y el mapa; Requiere atención ordena primero por gravedad y luego por antigüedad e incluye unidad, problema y acceso a evidencia.',
			'El mapa muestra la última ubicación, estado y antigüedad de la trama, agrupa marcadores y al tocar uno abre una ficha con unidad, estado, velocidad, combustible, voltaje, última trama y «Ver unidad».',
			'El resumen del día muestra distancia, combustible, cargas y ralentí con cobertura por métrica; los nulos no se convierten en cero y el rendimiento global solo usa km/L de las mismas unidades y periodo.',
			'La lista de unidades tiene encabezados fijos, scroll interno y orden por Unidad, Estado, Última trama, Combustible, Voltaje y Alerta prioritaria; en móvil permite scroll horizontal.',
			'No se muestra la tabla «Eventos recientes» ni su enlace «Ver todos»; los eventos se consultan en la sección Eventos.'
		]
	},
	{
		title: 'ELENA · 011 Mapa: sentido de movimiento en marcadores',
		kind: 'frontend',
		size: 'M',
		description:
			'Aplicar la Actualización 011: punta de flecha triangular en el marcador de cada unidad, orientada con el campo Angle del FMC125, sin línea y conservando el punto circular.',
		criteria: [
			'El marcador conserva el punto circular y añade solo una punta triangular del mismo color, sin línea, tallo ni trayectoria, a ~60 % del diámetro del punto.',
			'La punta gira con el ángulo GPS exacto y su orientación corresponde a 0° norte, 90° este, 180° sur, 270° oeste; la animación usa el arco más corto.',
			'Al detenerse o entrar en ralentí se conserva el último rumbo válido; sin rumbo previo se oculta la punta y se muestra «Rumbo no disponible».',
			'Un ángulo 0° se trata como norte válido; se rechazan valores nulos o fuera de rango y no se infiere un rumbo alternativo sin validación.',
			'La punta se compensa si el mapa se rota y se mantiene el tamaño del marcador en píxeles de pantalla.'
		]
	},
	{
		title: 'ELENA · 012 WhatsApp: avisos y resumen diario consolidado',
		kind: 'backend',
		size: 'L',
		description:
			'Aplicar la Actualización 012: avisos inmediatos de eventos y un solo resumen diario consolidado por flota, con plantillas, cobertura, deduplicación y trazabilidad.',
		criteria: [
			'Cada aviso válido se registra una vez (evento + transición + destino) y no se duplica por reintentos, actualizaciones de duración o cambios de dirección; se guardan estados pendiente/en envío/enviado/error.',
			'Las plantillas usan el formato de la especificación, omiten hora en avisos inmediatos dentro de la tolerancia y muestran «Evento registrado el …» cuando se supera.',
			'La dirección se obtiene de la posición histórica del evento; sin geocodificación se usa «Ubicación disponible en el mapa» y sin coordenadas «Ubicación no disponible»; nunca se inventan calle o coordenadas.',
			'El resumen diario se envía una sola vez por flota/grupo al día siguiente, con periodo 00:00–00:00 local en UTC equivalente, todas las unidades del alcance y cobertura por métrica.',
			'Kilómetros, ignición, ralentí, viajes, cargas y rendimiento respetan las definiciones de la especificación; no se promedian km/L individuales ni se convierten datos faltantes en cero.',
			'El mensaje consolidado respeta la longitud del proveedor; si no cabe, conserva totales, cobertura y unidades prioritarias, declara las adicionales y enlaza al reporte completo.'
		]
	},
	{
		title: 'ELENA · 013 WhatsApp: etapas de envío y preferencias',
		kind: 'backend',
		size: 'L',
		description:
			'Aplicar la Actualización 013: etapa 1 de pruebas internas con todos los eventos al grupo; etapa 2 de preferencias por usuario, empresa, permisos y reglas por evento/unidad.',
		criteria: [
			'Etapa 1: todos los eventos y transiciones válidos de las unidades de prueba llegan al grupo interno, incluidos los rutinarios, sin duplicar por trama y sin enviar a clientes.',
			'Etapa 2: el usuario solo puede elegir unidades autorizadas; permisos, destino verificado y empresa se comprueban en el servidor antes de cada envío y de cada enlace.',
			'Las reglas permiten combinaciones por evento y unidad (por ejemplo cargas de todas y extracciones de algunas) y el resumen diario tiene selección independiente.',
			'Revocar una unidad, rol o usuario bloquea avisos futuros y pendientes; un usuario nunca recibe eventos de otra empresa; varias reglas coincidentes generan un solo envío.',
			'Los nuevos tipos de evento no se suscriben automáticamente sin una regla explícita; se registra la razón de exclusión para diagnóstico.'
		]
	},
	{
		title: 'ELENA · 014 Notificaciones: configurador por usuario',
		kind: 'frontend',
		size: 'L',
		description:
			'Aplicar la Actualización 014: pantallas de administración de usuarios y «Mis notificaciones», con reglas por eventos/unidades/horarios, número verificado, resumen diario y vista previa.',
		criteria: [
			'Administración de usuarios distingue identificación, permisos, acceso a unidades (todas las actuales/futuras o selección específica) y habilitación de WhatsApp; empresa y rol se gestionan en el servidor.',
			'Mis notificaciones permite activar recepción, verificar número destino, agregar/editar/eliminar reglas y configurar el resumen diario de forma independiente.',
			'Cada regla tiene nombre, estado, unidades autorizadas, tipos de evento por familia, días, uno o varios intervalos horarios, zona IANA y comportamiento fuera de horario.',
			'El formulario valida al menos una unidad permitida, un evento y un horario válido; admite intervalos que cruzan medianoche y las opciones «No enviar fuera de horario» o «Enviar al comenzar el siguiente horario».',
			'La vista previa explica con texto real qué recibirá el usuario y muestra número verificado, zona horaria, fuera de horario y reglas inactivas; las preferencias persisten con registro de cambios.',
			'La suscripción no amplía permisos y la clave de deduplicación es evento + transición + destinatario/destino.'
		]
	},
	{
		title: 'ELENA · 015 Dashboard gerencial: filtros de estado',
		kind: 'frontend',
		size: 'L',
		description:
			'Aplicar la Actualización 015: dashboard gerencial con tarjetas de estado ordenadas, filtros que actualizan mapa y tabla, botón «Ver toda la flota» y resumen del día con cobertura.',
		criteria: [
			'La página se titula «Dashboard gerencial»; las tarjetas se ordenan Requieren atención, En movimiento, Estacionadas, Ralentí y Sin comunicación, con total de unidades del alcance.',
			'Al tocar una tarjeta se filtran mapa y tabla «Estado y alertas por unidad»; la tarjeta activa se marca y el conteo de referencia se conserva; cero coincidencias muestra «No hay unidades con este filtro».',
			'«Ver toda la flota» elimina el filtro de estado sin ampliar permisos ni borrar la selección de unidad; el filtro se mantiene al actualizar telemetría.',
			'La fecha del resumen solo afecta las métricas diarias; mapa y estados siguen siendo datos actuales con antigüedad y falta de comunicación visibles.',
			'La tabla mantiene Unidad, Estado, Última trama, Combustible, Voltaje y Alerta prioritaria, con ordenamiento por encabezados, scroll interno, cobertura por métrica y sin «Eventos recientes».'
		]
	},
	{
		title: 'ELENA · 016 WhatsApp: 29 plantillas de eventos',
		kind: 'backend',
		size: 'L',
		description:
			'Aplicar la Actualización 016: concentrar y programar las 29 plantillas de mensajes de eventos con encabezado en negritas, datos por línea y campos opcionales omitidos cuando falten.',
		criteria: [
			'Cada tipo de evento genera el texto exacto de la tabla concentrada, con unidad y evento en el primer renglón between asteriscos o con el formato aprobado vigente.',
			'Las líneas de datos usan solo valores válidos del servidor; los faltantes se omiten o se muestran como «Sin dato» sin convertirlos en cero.',
			'Apagada incluye recorrido, duración, velocidades, origen, destino y consumo estimado solo si está disponible; encendida incluye tiempo apagada y ubicación.',
			'Los avisos conservan la regla de geocerca prioritaria, el enlace al evento y la ausencia de duplicados por reintento.',
			'Las 29 plantillas se prueban con eventos de ejemplo y los campos de dirección corresponden a la posición histórica del evento.'
		]
	},
	{
		title: 'ELENA · 017 Combustible: Trace Dot de lectura cruda',
		kind: 'frontend',
		size: 'S',
		description:
			'Aplicar la Actualización 017: Trace Dot de 4 px junto al nivel de combustible en el dashboard y en la tarjeta de unidad, con la lectura cruda del último súper dato.',
		criteria: [
			'El punto gris azulado de 4 px aparece a la derecha del nivel en litros en la tabla de unidades y en la tarjeta de combustible.',
			'Al tocar o pasar el cursor se muestra unidad y fecha/hora de medición del último súper dato, con segundos y hora de Hermosillo.',
			'El punto solo aparece si existe el registro crudo; si aún no hay súper dato, se oculta.',
			'La misma lectura se consulta desde ambas vistas y una lectura confiable posterior actualiza el nivel sin borrar la referencia al último súper dato.'
		]
	},
	{
		title: 'ELENA · 018 Ralentí por tipo de servicio',
		kind: 'backend',
		size: 'M',
		description:
			'Aplicar la Actualización 018: confirmar ralentí según el tipo de servicio (30/20/10 minutos) con umbral general de 5 minutos para unidades sin clasificar, y notificar una sola vez al confirmar.',
		criteria: [
			'El catálogo de unidades permite elegir un tipo de servicio y muestra el tiempo de confirmación; Servicio pesado 30 min, Transporte de personal 20 min, Servicio ligero 10 min.',
			'Las unidades sin clasificar conservan el umbral general de 5 minutos hasta que se les asigne un servicio.',
			'El conteo inicia en la primera lectura válida a 0 km/h con ignición encendida; movimiento o apagado antes del umbral descartan la detención y la siguiente inicia un conteo nuevo.',
			'Al confirmar se abre un solo evento con inicio en la detención, se incluyen los minutos de espera y se cierra al moverse o apagarse.',
			'El cambio de umbral aplica a las detenciones siguientes de todas las unidades del servicio y el aviso de WhatsApp se envía una sola vez al confirmar.'
		]
	},
	{
		title: 'ELENA · 019 Velocidad máxima por unidad y 120 km/h en carretera',
		kind: 'backend',
		size: 'L',
		description:
			'Aplicar la Actualización 019: límite particular o por servicio por unidad, límite general de 120 km/h en carretera, detección de carretera y evento de exceso con 10 segundos de confirmación.',
		criteria: [
			'El catálogo permite «Usar límite del servicio» o «Usar límite particular» con km/h de la unidad; las unidades que heredan reciben los ajustes del servicio.',
			'En carretera confirmada se evalúa contra 120 km/h; al salir se vuelve al límite particular o del servicio; durante transiciones inciertas se conserva el último límite confirmado.',
			'El exceso inicia con la primera lectura válida superior al límite y se confirma tras 10 segundos continuos; una lectura igual al límite está permitida.',
			'El evento guarda unidad, tipo de servicio, límite vigente al inicio, origen (Carretera/Particular/Tipo de servicio), inicio, fin, duración, máxima alcanzada y ubicación del pico.',
			'Un solo evento continúa mientras el exceso persiga el mismo límite; el cierre se confirma tras 10 segundos continuos igual o inferior.',
			'El dashboard y la ficha distinguen «Límite configurado» de «Velocidad máxima alcanzada» y muestran el origen del límite; los cambios de configuración conservan el historial.'
		]
	},
	{
		title: 'ELENA · 020 WhatsApp: botones interactivos y respaldo numerado',
		kind: 'backend',
		size: 'M',
		description:
			'Aplicar la Actualización 020: botones de respuesta de WhatsApp mediante Meta Cloud API o Twilio (máximo 3) y menú numerado como respaldo con Baileys.',
		criteria: [
			'Los mensajes habilitados usan botones de respuesta con Meta Cloud API o Twilio y no superan 3 botones por mensaje.',
			'Cuando el canal es Baileys se mantiene el menú numerado de respaldo con las mismas acciones.',
			'Las respuestas de los botones se mapean a las acciones existentes y no duplican eventos ni avisos.',
			'El canal se elige por configuración y las credenciales del proveedor no se exponen en la interfaz.'
		]
	},
	{
		title: 'ELENA · 021 WhatsApp: resumen diario de unidades apagadas',
		kind: 'backend',
		size: 'M',
		description:
			'Aplicar la Actualización 021: resumen diario de unidades apagadas a una hora configurable, con tabla de unidad, hora de apagado y dirección.',
		criteria: [
			'El resumen se envía una vez al día a la hora configurada por el grupo o responsableautorizado.',
			'Incluye cada unidad apagada con hora de apagado y dirección (geocerca prioritaria cuando aplique).',
			'Si no hay unidades apagadas se envía un mensaje explícito de ausencia, no un mensaje vacío.',
			'El periodo, la zona horaria y el destinatario se registran y los envíos fallidos no se marcan como entregados.'
		]
	},
	{
		title: 'ELENA · 022 WhatsApp: resumen de las 10:00 con primer encendido',
		kind: 'backend',
		size: 'M',
		description:
			'Aplicar la Actualización 022: resumen de las 10:00 a. m. con el primer encendido del día y la ubicación actual de cada unidad.',
		criteria: [
			'El resumen se genera a las 10:00 (hora local configurada) con una tabla de unidades, primer encendido del día y ubicación actual.',
			'El primer encendido es la primera transición apagado→encendido desde 00:00 local; si no hubo, se indica «Sin encendido registrado».',
			'La ubicación actual usa la última posición válida y la regla de geocerca prioritaria.',
			'El envío es una sola vez por día y grupo; un fallo se registra y reintenta sin duplicar el resumen.'
		]
	},
	{
		title: 'ELENA · 023 Historial: escala de tiempo y hora exacta',
		kind: 'frontend',
		size: 'S',
		description:
			'Aplicar la Actualización 023: barra de reproducción del historial con escala de tiempo transcurrido y hora exacta del punto actual.',
		criteria: [
			'La barra muestra la escala del tiempo transcurrido y la hora exacta correspondiente al punto actual.',
			'El movimiento de la barra, el punto en el mapa y la hora exacta permanecen sincronizados.',
			'El usuario puede ubicar una hora precisa y ver el punto del recorrido en ese instante.',
			'La escala funciona en eventos cerrados y en curso sin horas inventadas.'
		]
	},
	{
		title: 'ELENA · 024 Geocerca prioritaria en mensajes de ubicación',
		kind: 'backend',
		size: 'S',
		description:
			'Aplicar la Actualización 024: en mensajes de evento con ubicación, mostrar primero la geocerca activa aplicable y solo si no existe mostrar la dirección.',
		criteria: [
			'Se verifica si el punto histórico del evento cae dentro de una geocerca activa aplicable.',
			'Si existe geocerca activa se muestra su nombre en lugar de la dirección; si no, se usa la dirección disponible.',
			'La regla aplica a todos los mensajes de WhatsApp con dirección o ubicación, incluidos avisos individuales y resúmenes.',
			'Si no hay geocerca ni dirección, se muestran los textos de respaldo «Ubicación disponible en el mapa» o «Ubicación no disponible».'
		]
	},
	{
		title: 'ELENA · 025 Geocercas inteligentes: unidades, empresa y evidencia',
		kind: 'frontend',
		size: 'M',
		description:
			'Aplicar la Actualización 025: en la tabla de geocercas inteligentes (solo administradores), mostrar unidades y empresa que las generaron y la evidencia de determinación.',
		criteria: [
			'La tabla de geocercas inteligentes es visible solo para administradores.',
			'Cada geocerca inteligente indica la unidad o unidades y la empresa que la generaron.',
			'Se muestra cómo se determinó: horarios recurrentes y tiempos máximos de permanencia en esa posición.',
			'Los datos de otras empresas no se exponen y la evidencia enlazada respeta permisos.'
		]
	},
	{
		title: 'ELENA · 026 WhatsApp: redacción según rango y autorizaciones',
		kind: 'backend',
		size: 'M',
		description:
			'Aplicar la Actualización 026: reglas de redacción de WhatsApp según el rango de la cuenta receptora y las autorizaciones otorgadas.',
		criteria: [
			'La cantidad y el detalle de la información dependen del rango y de las autorizaciones de la cuenta receptora.',
			'El servidor aplica las reglas antes de enviar; la interfaz no es la única barrera.',
			'Una cuenta con menos permisos no recibe unidades, métricas ni enlaces fuera de su alcance.',
			'Las reglas se documentan y se prueban con cuentas de distintos rangos y autorizaciones.'
		]
	},
	{
		title: 'ELENA · 027 Primer encendido del día',
		kind: 'backend',
		size: 'S',
		description:
			'Aplicar la Actualización 027: generar el evento «Primer encendido del día» solo para la primera transición apagado→encendido desde las 00:00 local, con hora y ubicación.',
		criteria: [
			'El evento se marca solo si la unidad no tuvo ningún encendido previo en el día local actual.',
			'Un encendido a las 23:58 del día anterior no cuenta para el día actual; un encendido a las 00:05 es el primero y bloquea los siguientes.',
			'Si ya hubo un encendido previo, el nuevo se registra como encendido normal y no como primer encendido.',
			'El mensaje incluye hora, ubicación y geocerca prioritaria, y complementa (sin duplicar) el resumen de las 10:00.'
		]
	},
	{
		title: 'ELENA · 028 Reporte de paso por puntos de control (RPC)',
		kind: 'backend',
		size: 'L',
		description:
			'Aplicar la Actualización 028: sección Reportes con Historial de recorridos y RPC; filtros de unidades, inicio, fin y punto de control; tabla ordenable y regla de entrada por radio.',
		criteria: [
			'El menú Reportes es desplegable con «Historial de recorridos» (renombrado) y «Reporte de paso por puntos de control».',
			'El RPC permite seleccionar una o varias unidades, fecha/hora de inicio y fin y punto de control; genera un solo reporte con todas.',
			'La tabla tiene columnas ordenables Fecha, Hora, Unidad, Punto de control, Tipo de evento, Permanencia y Ruta / Línea; Ruta/Línea muestra «Sin asignar» hasta que exista el asignador.',
			'Un paso se cuenta cuando la posición GPS cae dentro del radio del punto, con un solo registro por entrada aunque haya varias lecturas seguidas.',
			'La definición del catálogo de puntos de control y su radio queda documentada como pendiente de validación.'
		]
	},
	{
		title: 'ELENA · 029 Ficha de unidad de transporte de personal',
		kind: 'frontend',
		size: 'L',
		description:
			'Aplicar la Actualización 029: cinco tarjetas diarias de gestión de ruta para unidades «Transporte de Personal»: terminal, km/tiempo en servicio, viajes, cumplimiento de puntos de control y excesos en ciudad.',
		criteria: [
			'Las cinco tarjetas se muestran únicamente cuando el tipo de servicio de la unidad es «Transporte de Personal» y se calculan desde las 00:00 local hasta la consulta.',
			'Tiempo en terminal suma estancias en la geocerca designada; km y tiempo en servicio usan el trazo de la ruta asignada y una parada suma tiempo con 0 km.',
			'Viajes cuenta cada recorrido completo en la fecha local de cierre; una vuelta en curso no entra al total hasta cumplir la regla de cierre.',
			'Cumplimiento de puntos de control evalúa cada vuelta contra los pasos esperados y muestra pasos cumplidos/esperados y porcentaje; el acumulado diario solo usa vueltas cerradas y la vuelta en curso se muestra aparte.',
			'Excesos de velocidad en ciudad cuentan episodios sobre el límite urbano, incluso fuera del trazo; lecturas consecutivas son un solo exceso y se excluyen los tramos de carretera.',
			'Si falta configuración se muestra «Sin configurar»; sin vueltas cerradas, «Sin vueltas cerradas».'
		]
	},
	{
		title: 'ELENA · Pendiente: ficha de unidad y navegación',
		kind: 'frontend',
		size: 'M',
		description:
			'Puntos pendientes 1–3 del documento: abrir la ficha de unidad al seleccionarla, conservar el filtro correcto y cerrar el selector al elegir.',
		criteria: [
			'Al seleccionar una unidad se abre su ficha y la página se desplaza al inicio del encabezado.',
			'Al entrar desde el dashboard a la tabla filtrada de la unidad, esta se muestra con el filtro correcto de «Todas» en lugar de quedar atrapada en el filtro anterior.',
			'Al tocar el filtro de unidades del dashboard se cierra la ventana desplegable y se navega a la hoja del vehículo.'
		]
	},
	{
		title: 'ELENA · Pendiente: encabezado, último viaje e ignición del día',
		kind: 'frontend',
		size: 'M',
		description:
			'Puntos pendientes 4–6: más presencia de la última dirección, abrir el popup del último viaje y mostrar primera ignición y tiempo total encendido del día seleccionado.',
		criteria: [
			'La última dirección obtenida tiene mayor presencia en la cabecera de la ficha.',
			'Al pulsar «Último viaje» se abre el popup del evento registrado de ese viaje.',
			'Junto al odómetro del día se muestran primera ignición y tiempo total encendido del día seleccionado, sumando solo la parte de cada intervalo que corresponde al día.',
			'Si la unidad ya estaba encendida a medianoche se cuenta desde 00:00 sin registrar una nueva ignición; sin transición se muestra «Sin encendido registrado».',
			'El día en curso se cuenta hasta la última hora confirmada y los datos incompletos se marcan «Parcial» o «Sin datos».'
		]
	},
	{
		title: 'ELENA · Pendiente: mapa, tabla y eventos de la ficha',
		kind: 'frontend',
		size: 'M',
		description:
			'Puntos pendientes 7–9: mapa con solo la unidad seleccionada, tabla filtrada por unidad y eventos de movimiento con inicio, fin y velocidades.',
		criteria: [
			'El mapa de la ficha mantiene visible únicamente el punto de la unidad seleccionada.',
			'La tabla de eventos se filtra automáticamente por la unidad y oculta solo «Buscar unidad», conservando los demás filtros aplicables.',
			'Los eventos de movimiento cerrados muestran punto y hora de inicio, punto y hora de fin, y velocidades media y máxima del intervalo.',
			'Se identifica cómo detectar las detenciones entre eventos sin confundirlas con otros estados.'
		]
	},
	{
		title: 'ELENA · Pendiente: interacción de tarjetas, gráficas y cargas',
		kind: 'frontend',
		size: 'M',
		description:
			'Puntos pendientes 10–11: definir qué abre cada tarjeta y gráfica, y ampliar la tarjeta de cargas con la semana, la última carga y su fecha/hora/litros.',
		criteria: [
			'Cada tarjeta y gráfica tiene una acción definida y documentada (qué abre, qué datos muestra y de dónde salen).',
			'La tarjeta de cargas muestra la sumatoria de litros y el número de cargas de la semana.',
			'Debajo se muestra la última carga con fecha, hora y litros.',
			'Las tarjetas dejan de llevar por defecto a gráficas no relacionadas y los enlaces respetan el periodo seleccionado.'
		]
	},
	{
		title: 'ELENA · Pendiente: algoritmo de combustible UL-212',
		kind: 'backend',
		size: 'L',
		description:
			'Puntos pendientes 12–13: corregir la carga baja falsa de la Hilux e implementar la validación del Súper Dato del sensor UL-212 con 60 segundos continuos de condiciones.',
		criteria: [
			'La validación del Súper Dato inicia con vehículo nivelado (±0.30° respecto a la referencia calibrada), ignición apagada, velocidad 0 km/h y movimiento = No.',
			'Se exigen al menos 60 segundos continuos con horas reales de las muestras; el conteo se reinicia si falla una condición o hay un hueco sin confirmar.',
			'Al completar el periodo se registra una lectura válida sin variaciones anómalas como Súper Dato, con fecha, hora y clasificación, y actualiza la gráfica de combustible.',
			'El Súper Dato se registra de inmediato en la tabla de combustible procesado y sustituye la ventana de cinco minutos del mismo periodo sin generar un segundo resultado.',
			'Las lecturas inválidas, desconectadas o ausentes quedan excluidas y la carga baja falsa de la Hilux no se repite.'
		]
	},
	{
		title: 'ELENA · Pendiente: eventos inteligentes y severidad en carretera',
		kind: 'data',
		size: 'M',
		description:
			'Puntos pendientes 14–16: iniciar predicciones de eventos inteligentes, aplicar líneas de carril solo en carretera y hacer la evaluación de manejo más estricta en carretera.',
		criteria: [
			'Las predicciones de eventos inteligentes se construyen sobre los datos disponibles y se documenta su fuente y validación.',
			'Las líneas de carril solo son válidas cuando la coordenada indica carretera.',
			'La evaluación de parámetros de manejo tiene mayor severidad en carretera que en ciudad.',
			'Las reglas nuevas no sustituyen los umbrales vigentes sin validación con datos reales.'
		]
	}
];

const sqlString = (value) => `'${String(value).replace(/'/g, "''")}'`;

const taskRows = cards
	.map(
		(card) =>
			`\t(${sqlString(card.title)}, ${sqlString(card.description)}, 'backlog', ${sqlString(card.kind)}, ${sqlString(card.size)})`
	)
	.join(',\n');

const criteriaRows = cards
	.flatMap((card) =>
		card.criteria.map((criterion, index) => `\t(${sqlString(card.title)}, ${sqlString(criterion)}, ${index + 1})`)
	)
	.join(',\n');

const sql = `-- ============================================================
-- KanBea · Tarjetas Kanban generadas desde el documento ELENA
-- Control de solicitudes y cambios (folios 001–029 + pendientes)
-- Generado con: node scripts/generate-elena-cards.mjs
--
-- Uso:
--   1. Ejecuta este archivo en el SQL Editor de Supabase.
--   2. Las tarjetas quedan en la columna Bandeja (status = backlog).
--   3. Asigna dueño y fecha desde el tablero o con un UPDATE.
--
-- Idempotente por título: volver a ejecutarlo no duplica tarjetas
-- ni criterios. Los códigos FT/BK/BUG/... se generan con el trigger
-- de public.tasks según el campo kind.
-- ============================================================

begin;

insert into public.tasks (title, description, status, kind, size)
select v.title, v.description, v.status, v.kind, v.size
from (values
${taskRows}
) as v(title, description, status, kind, size)
where not exists (
	select 1 from public.tasks t where t.title = v.title
);

insert into public.task_criteria (task_id, text, sort_order)
select t.id, c.criterion, c.sort_order
from (values
${criteriaRows}
) as c(title, criterion, sort_order)
join public.tasks t on t.title = c.title
where not exists (
	select 1
	from public.task_criteria tc
	where tc.task_id = t.id and tc.text = c.criterion
);

-- Opcional: asignar todas las tarjetas ELENA al rol desarrollador.
-- Descomenta y ajusta si quieres que aparezcan con dueño desde el inicio.
-- update public.tasks
-- set owner_id = (
-- 	select id from public.profiles where role = 'desarrollador' order by created_at limit 1
-- )
-- where title like 'ELENA · %' and owner_id is null;

commit;

-- Verificación rápida:
-- select count(*) as tarjetas_elena from public.tasks where title like 'ELENA · %';
`;

const outputPath = resolve('supabase/elena_cards.sql');
writeFileSync(outputPath, sql, 'utf8');
console.log(`Generado ${outputPath}: ${cards.length} tarjetas, ${cards.reduce((total, card) => total + card.criteria.length, 0)} criterios.`);
