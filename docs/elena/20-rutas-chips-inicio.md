---
title: "ELENA · Rutas en el inicio: chips y trazo en el mapa"
type: other
status: active
---

# Rutas en el inicio: chips y trazo en el mapa

## Endpoint de chips por ruta

- `GET /api/admin/rutas/chips` (commit `7670a92`): lista las rutas activas de la empresa de la sesión con sus unidades. Lo puede leer cualquier rol de la empresa (no exige administrador).
- Alcance: la empresa sale del token. Solo quien gestiona todas las empresas puede pedir otra con `?idempresa=N`.
- Cada ruta de la respuesta (`RutaChipDto`) trae `id`, `nombre`, `unidades` (idautobus asignados, sin repetir) y `geometria`: el trazo en GeoJSON (LineString), o `null` si no tiene. El trazo se añadió en `37b3e19`.
- Solo devuelve rutas con `activo = true` y `estado = 'activa'`. No expone paradas ni datos de administración.

## Chips en el Inicio

- En el Inicio (`/`), los roles `usuario` y `admin` de empresa ven chips por ruta de su empresa; superadmin y administración interna siguen viendo chips por ciudad. (Commits frontend `6511d76` y `084e6dd`.)
- Hay un chip por ruta activa y, si hay unidades visibles sin ruta asignada, también un chip `Sin ruta`. Cada chip cuenta solo las unidades visibles para la persona.
- El listado llega de `src/lib/api/rutas.ts` → `listarRutasChips()`, que llama a `/rutas/chips`. Antes se usaba el listado de administración, que al rol `usuario` le respondía 403 y por eso los chips caían a ciudades.
- El encabezado dice "Rutas de tu empresa" cuando hay chips de ruta; si no, usa el encabezado de zonas por ciudad ("Zonas de tu flota").

## Trazo en el mapa de la flota

- Al elegir un chip de ruta, el mapa de la flota pinta el trazo de esa ruta **debajo de las unidades**: una cinta blanca (9 px) con la línea violeta `#7C3AED` (5 px) encima, con el nombre de la ruta como tooltip.
- El trazo va en su propia capa (`ruta-elegida`, z-index 350) para no tapar los marcadores; al elegirla, el mapa se encuadra al trazo.
- El chip `Sin ruta` no pinta trazo, y una ruta sin geometría tampoco. (Commit frontend `020421f`: `GpsMap.svelte`, `dashboard.svelte.ts` y `+page.svelte`.)

## Referencias

- Backend: `admin/Admin.Api/Controllers/RutasController.cs`, `admin/Admin.Application/Rutas.cs` (`ChipsAsync`), `admin/Admin.Application/Dtos.cs` (`RutaChipDto`), `admin/Admin.Infrastructure/RutaRepository.cs` (`UnidadesDeRutasAsync`).
- Frontend: `src/lib/api/rutas.ts`, `src/lib/control/dashboard.svelte.ts`, `src/routes/(app)/+page.svelte`, `src/lib/components/maps/GpsMap.svelte`.
- Documentos relacionados: `ELENA · Geocercas inteligentes, rutas y puntos de control`, `ELENA · Frontend y estándares de interfaz`.
