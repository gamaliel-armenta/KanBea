---
title: "ELENA ADR-005 · Un solo umbral de batería en reposo"
type: adr
status: active
---

# ADR-005: Un solo umbral de batería en reposo

## Contexto

El monitoreo de batería nació con perfiles de carga por voltaje (ligero/pesado), bandas de advertencia y prioritaria, y umbrales en JSON dentro de `fuel_config`. El resultado fue demasiados eventos: advertencias que no distinguían un problema real, eventos duplicados y reglas que el usuario final no entendía. En particular, una batería de 12 V en reposo en 12.2 V y una de 24 V en 24.4 V generaban alertas distintas según el perfil.

## Decisión

- Hay un único umbral de **reposo mínimo** por voltaje nominal: `12.0 V` para 12 V y `24.0 V` para 24 V (bajó desde 12.2/24.4 el 8 de diciembre de 2026).
- Hay un solo tipo de evento de batería: la advertencia. Se retiraron los eventos de prioritaria y la banda intermedia (24.0–24.5).
- Los perfiles de carga (alternador) siguen existiendo por voltaje nominal, en `public.baterias` (catálogo, 74 filas) y en `fuel_config.bateria_*_v` (overrides por unidad). `_perfiles_default` queda sólo como respaldo.
- El voltaje nominal de la unidad se copia de `autobuses.bateria_tipo` (12v / 24v) a `sistema_voltaje` por trigger; si está nulo, el job lo detecta con bandas antes de calcular.

## Consecuencias

- Los eventos viejos no se borran solos: para depurar hay que revisar `fuel_config`, `fuel_bateria_reciente` y `fuel_events` con las reglas nuevas.
- Si se cambia un umbral, hay que recalcular con `uv run elena-fuel bateria --recalcular --desde "AAAA-MM-DD"`.
- El calibrado del voltaje durante carga sigue documentado en "ELENA · Batería y sistema de carga".

## Referencias

- `elena-pipeline/docs/bateria-umbrales.md`.
- Chats de `elena-pipeline` y `elena` (dic 2026) sobre la unificación de umbrales.
