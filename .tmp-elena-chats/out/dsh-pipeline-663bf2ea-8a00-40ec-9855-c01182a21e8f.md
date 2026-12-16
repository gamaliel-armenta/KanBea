# SESION DSH: Trabaja en el repo `C:\Users\armen\Deskt
Archivo: session.v4.jsonl.zstd
Registros: 366 | Tipos de usuario: {"user":1,"runtime-context":1,"skill-catalog":1,"time-context":1}

## USUARIO 2026-12-04T01:00:56.953Z
Trabaja en el repo `C:\Users\armen\Desktop\SISTEMA BEA\Proyecto ELENA\elena-pipeline`, rama `control-cambios`, sin tocar archivos C# ni `src/elena/cli_fuel.py`.

Implementa SOLO estos archivos nuevos:
1. `src/elena/rutas_candidatas.py`
2. `tests/test_rutas_candidatas.py`

Objetivo: generar rutas candidatas a partir de `gps_records` históricos, sin activarlas automáticamente.

Contexto existente:
- `src/elena/rutas.py` ya tiene `RutaModel`, `map_match` (HMM), `eta_minutos`, `desvio_maximo`, `evaluar_viajes`.
- `src/elena/geocercas_sugeridas.py` tiene `Punto`, `detectar_paradas`, `kalman_suavizar`, `_clusterizar`, `Configuracion`.
- `gps_records` tiene `imei, recorded_at, speed, ignicion, latitude, longitude, odometro_total`.
- `dispositivos` relaciona `imei` con `idautobus`; `autobuses` tiene `idempresa`.
- La tabla `rutas` tendrá (migración 67): `estado varchar(16) DEFAULT 'activa'`, `origen varchar(16) DEFAULT 'manual'`, `confianza numeric(5,2)`, `recurrencia integer`, `nota_revision text`; además de `idempresa,nombre,descripcion,idautobus,geometria jsonb,activo`.
- `ruta_paradas` tiene `idruta,orden,idgeocerca,nombre,lat,lon,radio_m`.

Diseño requerido:
- `ConfiguracionRutas(idempresa, dias=60, min_viajes=3, max_unidades=50, tolerancia_m=250, confianza_min=60, dry_run=False, usar_kalman=True)`.
- Leer unidades activas con IMEI.
- Segmentar `gps_records` en viajes: gap > 20 min o ignición falsa/velocidad < 3 km/h sostenida; mínimo 5 puntos y 300 m.
- Suavizar con Kalman existente si está disponible; simplificar a máximo 200 puntos.
- Calcular firma de viaje: punto inicial/final redondeado ~250 m, distancia, duración; agrupar viajes similares (rejilla/union-find o clave).
- Para cada grupo con al menos `min_viajes`, elegir la trayectoria representativa (la más cercana a la mediana de puntos o la de mediana de distancia), generar GeoJSON `LineString` con coordenadas `[lon,lat]`.
- Detectar hasta 8 paradas representativas usando `detectar_paradas` o una versión simple; insertar `ruta_paradas` con nombre `Parada 1..N` y radio 150.
- `confianza` 0-100 según recurrencia, consistencia y número de unidades; `recurrencia` = cantidad de viajes.
- Insertar en `rutas` como `estado='sugerida'`, `origen='historica'`, `activo=false`, `nota_revision` JSON con algoritmo/ventana; nunca actualizar una ruta existente ni activar.
- Deduplicar contra rutas ya existentes por nombre/geometría cercana.
- `generar_rutas_candidatas(conn, cfg)` devuelve un resumen con unidades, viajes, grupos, candidatas, omitidas.
- CLI no; solo función y dataclasses.

Tests con stubs/mocks (sin PostgreSQL): segmentación, agrupación, geometría LineString, confianza, dry-run no inserta, y deduplicación. Usa `pytest`; no dependas de red.

Al terminar: ejecuta `python -m py_compile` y `pytest tests/test_rutas_candidatas.py`, y reporta archivos, firmas y resultado. No hagas commit/push. No modifiques archivos existentes.
Your final answer is delivered automatically if your parent is still online. Include the result and relevant evidence in that answer; the parent does not receive your full transcript, tool output, or reasoning. If your last action is a message to your parent, the completion notice omits your final answer; include the result and relevant evidence in that message.

## ASISTENTE 2026-12-04T01:00:59.997Z (con herramientas)
⏵ Explorando el repo y los módulos existentes

Voy a inspeccionar la estructura del proyecto y los módulos de referencia antes de escribir código.

## ASISTENTE 2026-12-04T01:03:55.616Z (con herramientas)
⏵ Escribiendo `rutas_candidatas.py`

Ya tengo el contexto necesario. Implemento el módulo puro y la capa de persistencia.

## ASISTENTE 2026-12-04T01:06:11.466Z (con herramientas)
⏵ Corrigiendo deduplicación punto‑a‑segmento y un índice del test

La deduplicación por geometría falló por una causa real: el Hausdorff comparaba solo vértices. Una ruta existente guardada como `[inicio, fin]` (555 m en línea recta) no encontraba correspondencia con los puntos intermedios del candidato, a 500 m del vértice más cercano. Voy a corregir la función para medir distancia punto‑a‑segmento (proyección local), no punto‑a‑vértice, y ajusto el índice del parámetro `radio` en el test.

## ASISTENTE 2026-12-04T01:07:35.213Z (con herramientas)
⏵ Endureciendo validación, geometría y detección de paradas

Además de la corrección ya validada, encontré tres puntos que conviene cerrar antes de reportar: configuración inválida puede provocar `ZeroDivisionError` en la rejilla, una geometría `jsonb` malformada puede tumbar el lote completo, y las paradas intermedias se detectaban después de simplificar la trayectoria (se pierden en viajes largos). Los corrijo en el módulo nuevo y añado cobertura.

## ASISTENTE 2026-12-04T01:09:09.697Z
⏵ Cierro con reporte y evidencias

Gamaliel, la implementación está lista y verificada. Me limité a los dos archivos nuevos; no toqué C#, `cli_fuel.py` ni archivos existentes, y no hice commit ni push.

## Archivos creados

| Archivo | Contenido |
|---|---|
| [rutas_candidatas.py](src/elena/rutas_candidatas.py) | Módulo completo: configuración, segmentación, agrupación, geometría, paradas, confianza, deduplicación y persistencia |
| [test_rutas_candidatas.py](tests/test_rutas_candidatas.py) | 9 pruebas con conexión PostgreSQL simulada, sin red ni base real |

## Firmas principales

| Elemento | Firma / ubicación |
|---|---|
| Configuración | `ConfiguracionRutas(idempresa: int, dias=60, min_viajes=3, max_unidades=50, tolerancia_m=250.0, confianza_min=60.0, dry_run=False, usar_kalman=True)` — [línea 48](src/elena/rutas_candidatas.py#L48) |
| Segmentación | `segmentar_viajes(puntos, *, gap_max_min=20.0, min_puntos=5, min_distancia_m=300.0, ventana_parada=3) -> list[list[Punto]]` — [línea 223](src/elena/rutas_candidatas.py#L223) |
| Agrupación | `agrupar_viajes(viajes, tolerancia_m=250.0) -> list[list[Viaje]]` — [línea 352](src/elena/rutas_candidatas.py#L352) |
| Confianza | `calcular_confianza(viajes, *, min_viajes=3) -> float` — [línea 409](src/elena/rutas_candidatas.py#L409) |
| Candidata | `construir_candidata(grupo, numero, cfg, *, desde=None, hasta=None) -> CandidataRuta | None` — [línea 481](src/elena/rutas_candidatas.py#L481) |
| Generación | `generar_rutas_candidatas(conn: Connection, cfg: ConfiguracionRutas) -> ResumenRutas` — [línea 811](src/elena/rutas_candidatas.py#L811) |
| Dataclasses auxiliares | `FirmaViaje`, `Viaje`, `ParadaCandidata`, `CandidataRuta`, `ResumenRutas` |

## Decisiones relevantes

- **Deduplicación corregida a punto‑a‑segmento:** el primer intento comparaba solo vértices y fallaba con rutas existentes guardadas como `[inicio, fin]`; una trayectoria recta de 555 m quedaba a 500 m del vértice más cercano. Ahora `_distancia_punto_segmento_m` proyecta localmente y el Hausdorff muestreado reconoce la misma calle. Esto lo detectó la prueba de deduplicación, no una revisión superficial.
- **Paradas detectadas antes de simplificar:** `Viaje` conserva las paradas detectadas sobre el segmento original. En viajes largos, simplificar a 200 puntos podía eliminar las paradas intermedias antes de `detectar_paradas`.
- **Geometría existente malformada:** `_coords_geometria` ignora coordenadas que no sean listas/tuplas; una fila `jsonb` corrupta ya no tumba el lote completo.
- **Validación de configuración:** `tolerancia_m<=0`, `dias<1`, `confianza_min` fuera de 0–100, etc. lanzan `ValueError` en vez de provocar división por cero o resultados absurdos.
- **Persistencia:** solo `INSERT` en `rutas` (`estado='sugerida'`, `origen='historica'`, `activo=false`) y `ruta_paradas`; nunca `UPDATE` ni activación. La ruta y sus paradas van en una transacción.
- **`max_unidades=0`** significa sin límite, documentado en la dataclass.

## Pruebas ejecutadas

```text
python -m py_compile src/elena/rutas_candidatas.py tests/test_rutas_candidatas.py  → exit 0
pytest tests/test_rutas_candidatas.py -q                                           → 9 passed
```

| Prueba | Qué valida |
|---|---|
| `test_segmenta_por_hueco_y_parada_sostenida` | Cortes por gap > 20 min y parada sostenida; cierre con los puntos iniciales de la parada |
| `test_segmenta_descarta_viajes_cortos` | Mínimos de 5 puntos y 300 m |
| `test_agrupa_viajes_similares_y_separa_otros` | Union‑find por inicio/fin y distancia; separa rutas distintas |
| `test_simplifica_y_genera_line_string_lon_lat` | 500→200 puntos, GeoJSON `LineString`, orden `[lon, lat]`, paradas 1..N con radio 150 |
| `test_confianza_por_recurrencia_consistencia_y_unidades` | La confianza sube con recurrencia/unidades y baja con inconsistencia; rango 0–100 |
| `test_dry_run_calcula_pero_no_inserta` | Calcula resumen y no emite `INSERT` |
| `test_configuracion_rechaza_valores_invalidos` | `ValueError` ante parámetros inválidos |
| `test_deduplica_por_geometria_y_por_nombre` | Dedupe por geometría, por nombre y tolerancia a geometría malformada |
| `test_inserta_ruta_sugerida_inactiva_y_sus_paradas` | Inserta ruta + paradas, literales `'sugerida'`, `'historica'`, `false`, y ningún `UPDATE` |

Las 2 advertencias de `pytest` son del entorno, no del código: opción desconocida `tdd_guard_project_root` y un problema de permisos al escribir `.pytest_cache`.

## Observaciones de integración

1. **Migración de columnas:** la inserción depende de que se apliquen las columnas `estado`, `origen`, `confianza`, `recurrencia` y `nota_revision`. En el checkout existe `sql/67_rutas_candidatas.sql` con esos `ALTER TABLE`; no forma parte de mis dos archivos y no lo modifiqué. Hay que confirmar que el proceso de migraciones la ejecute antes de usar la función.
2. **Numeración duplicada:** conviven `sql/67_rutas_candidatas.sql` y `sql/67_rutas_notificaciones.sql`. Si el runner usa el prefijo numérico como clave única, una de las dos podría no aplicarse; conviene renumerar una de ellas en el frente que corresponda.
3. **Sin PostgreSQL real:** las pruebas usan stubs; no validan que el esquema real tenga todas las columnas, restricciones o permisos. Esa verificación queda para la integración.