---
title: "ELENA · Batería y sistema de carga"
type: other
status: active
---

# Batería y sistema de carga

## Perfiles y configuraciones

- Catálogo de perfiles: `public.baterias` (74 filas).
- Overrides por unidad: `fuel_config.bateria_*_v`.
- `fuel_config._perfiles_default` se conserva sólo como respaldo.
- El perfil nominal de la unidad se guarda en `autobuses.bateria_tipo` (`12v`, `24v`, `otro`), con `bateria_voltaje_nominal`, y se copia a `sistema_voltaje` por trigger (migración `76` y `77`). Si está nulo, el job lo detecta por bandas antes de calcular.
- `fuel_config.tipo_bateria` (`ligero` / `pesado`) selecciona el perfil de carga (migración `82`).

## Umbrales vigentes

| Concepto | 12 V | 24 V |
| --- | --- | --- |
| Reposo mínimo (evento) | 12.0 V | 24.0 V |
| Carga — perfil ligero | 13.2–14.4 V | 27.0–28.8 V |
| Carga — perfil pesado | 13.6–14.8 V | 27.4–29.2 V |
| Banda de advertencia antigua | 11.0–13.2 V | 23.0–26.4 V |

- El umbral de reposo bajó de 12.2/24.4 V a 12.0/24.0 V el **2026-12-08**.
- Desde el **2026-12-12** hay un solo umbral de reposo y un solo evento de advertencia: se quitaron el evento prioritario y la banda de 24.0–24.5 V.
- Los eventos viejos no se borran solos; ver `fuel_events` con las reglas nuevas.

## Cómo se detecta

- Estacionamiento mínimo: 120 min; hueco permitido 15 min; se descartan 60 min del inicio.
- Mediana de 30 min con al menos 4 lecturas.
- Carga baja: 3 lecturas seguidas.
- Reposo: 5 min sostenidos (con hueco > 2 min).
- Se comparan 10 episodios comparables para clasificar caída y carga.

## Recalcular

```powershell
uv run elena-fuel bateria --recalcular --desde "2026-11-17"
```

- Usar `--recalcular` tras cambiar umbrales.
- Diagnóstico: revisar `fuel_config`, `fuel_bateria_reciente` y `fuel_events`.

## Caso conocido

Una unidad CORBER con perfil 24 V guardado que medía 12 V generó 39 eventos falsos. La causa fue el perfil nominal incorrecto; se corrigió con la detección por bandas. Revisar `sistema_voltaje`/`bateria_tipo` cuando un patrón de eventos no cuadre con el voltaje medido.

## Referencias

- `elena-pipeline/docs/bateria-umbrales.md`, `docs/bateria-front.md`, `docs/front-bateria-resumen.md`, `docs/api-bateria-express.md`.
- Chats de `elena-pipeline` y `elena` (nov–dic 2026).
