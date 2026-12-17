---
title: "ELENA · Geocercas como puntos de control de las rutas"
type: other
status: active
---

# Geocercas como puntos de control de las rutas

## Comando `ligar-geocercas-rutas`

```powershell
uv run elena-fuel ligar-geocercas-rutas
uv run elena-fuel ligar-geocercas-rutas --empresa 1
uv run elena-fuel ligar-geocercas-rutas --ruta 325 --aplicar
```

- Código: `src/elena/rutas_geocercas.py`; commit `6e2c828`.
- Sin `--aplicar` solo muestra el plan: no escribe nada en la base.
- Recorre las rutas activas que tienen trazo y les liga como puntos de control las geocercas **de su misma empresa** que están activas y que definió o aprobó una persona (`tipo = 'manual'` o con `revisado_por`).
- Por cada ruta y geocerca en la que entra su trazo:
  - Si la ruta ya tiene una parada ligada a esa geocerca, no la toca.
  - Si hay una parada sin geocerca, o ligada a una geocerca de otra empresa, con su centro dentro de la geocerca, liga esa parada (toma el nombre de la geocerca) y no duplica el punto.
  - Si no, agrega una parada nueva en el lugar que le toca a lo largo del trazo (la primera vez que entra) y recorre un lugar las paradas que siguen.
- Para ubicar la entrada, el trazo se muestrea cada 10 m. El orden de las paradas se respeta con el avance sobre el trazo.
- Una geocerca convertida en parada: el círculo usa su centro y su radio; el polígono usa el promedio de sus vértices y el radio máximo. El radio se limita a 20–5000 m.
- Se corre a mano cuando se crean geocercas o rutas nuevas. Al cambiar las paradas cambia la firma de la ruta y el ciclo de 5 minutos recalcula `ruta_pasos`.
- La documentación de ELENA (`docs/geocercas.md`) describe el mismo procedimiento.

## Ley California en la Línea 10

- Migración `202612161600_ruta_paradas_ley_california.sql`: deja la geocerca "Ley California" como punto de control de las cuatro rutas de la Línea 10. Cada empresa usa su geocerca:
  - TRANSEI (5): geocerca 73 → rutas 325 "Línea 10 California" y 335 "Línea 10 Miguel Alemán".
  - TROBSA (6): geocerca 110 → rutas 336 "Línea 10 California" y 327 "Línea 10 Miguel Alemán".
- La parada se inserta en el orden que le toca a lo largo del trazo (km ~19–20 de un circuito de ~39 km). Es idempotente: si la ruta ya tiene una parada ligada a esa geocerca, no hace nada. Valida que la geocerca sea "Ley California" de la misma empresa y falla sin aplicar nada si la parada de referencia ya no existe.
- Migración `202612171000_ruta_paradas_ley_california_orden.sql`: corrige el orden en las rutas 325 y 336. "Ley California" (km ~19.4) va **antes** de "Parada - Avenida Miguel Alemán 2" (km ~32); la migración intercambia las posiciones solo si siguen en ese orden; si no, no hace nada.

## Referencias

- `elena-pipeline/docs/geocercas.md`, `docs/viajes-como-funciona.md`.
- `elena-pipeline/src/elena/cli_fuel.py` (comando `ligar-geocercas-rutas`), `src/elena/rutas_geocercas.py`, pruebas en `tests/test_rutas_geocercas.py`.
- Migraciones: `sql/202612161600_ruta_paradas_ley_california.sql`, `sql/202612171000_ruta_paradas_ley_california_orden.sql`.
- Documentos relacionados: `ELENA · Geocercas inteligentes, rutas y puntos de control`, `ELENA · Viajes`.
