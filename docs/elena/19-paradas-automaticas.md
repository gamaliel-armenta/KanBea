---
title: "ELENA · Paradas automáticas: cómo se generan"
type: other
status: active
---

# Paradas automáticas: cómo se generan

Las paradas automáticas se crean **solo cuando el sistema sugiere una ruta nueva**, con el comando `sugerir-rutas` (`src/elena/rutas_candidatas.py`). Después de eso no cambian solas.

## Las seis etapas

### 1. Partir el GPS en viajes

Toma el GPS de cada unidad de los últimos 60 días y lo parte en viajes. Un viaje termina cuando pasa una de estas tres cosas:

- La unidad se queda quieta 8 minutos o más en una base (casa del operador, patio o base).
- La unidad se queda quieta 45 minutos o más en cualquier lugar.
- El GPS deja de mandar datos más de 20 minutos.

### 2. Juntar viajes parecidos

Compara la forma de cada viaje con los demás. Si al menos 3 viajes hacen el mismo recorrido (con 150 m de tolerancia), forman una ruta. El viaje que más se parece a todos los demás da el trazo de la ruta.

### 3. Buscar detenciones en cada viaje

Dentro de cada viaje, una **detención** es un momento en que la unidad cumple las tres condiciones:

- va a 3 km/h o menos,
- se queda dentro de un círculo de 60 m,
- durante 30 segundos o más.

### 4. Ubicar cada detención sobre el trazo

Cada detención se coloca sobre el trazo de la ruta. Se descarta en dos casos:

- Si quedó a más de 60 m del trazo, a un lado de la calle.
- Si está a menos de 150 m del inicio o del fin, porque esa es la terminal.

### 5. Votación

Junta las detenciones que caen en el mismo tramo de calle (a menos de 80 m una de otra). Ese grupo se vuelve **parada** solo si aparece en **la mitad o más de los viajes** de la ruta.

- Ejemplo: la ruta tiene 20 viajes y en 12 la unidad se detuvo en el mismo lugar. Eso es 60 %, así que se vuelve parada.
- Si se detuvo ahí solo en 8 viajes (40 %), no se vuelve parada.

### 6. Ponerle nombre

- Si la parada cae dentro de una geocerca activa, toma el nombre de la geocerca y queda ligada a ella. Así se ligaron Pascola y Waldos.
- Si no, busca la calle o la colonia en el mapa y la nombra "Parada - Avenida Miguel Alemán". Si el nombre ya se usa en la ruta, le agrega un número ("… 2").
- Las terminales se llaman "Inicio - …", "Fin - …" o "Terminal - …".

## Radios de cada punto de control

- Paradas intermedias: radio de 80 m.
- Terminales: radio de 150 m.

## Por qué muchas paradas automáticas no son paradas reales

El algoritmo **no sabe por qué** se detuvo la unidad. Solo sabe que se detuvo 30 segundos o más en el mismo lugar en la mitad de los viajes. Por eso una parada automática puede ser:

- una parada real de pasaje,
- un semáforo donde siempre toca rojo,
- un tope o un cruce donde siempre hay tráfico.

Las paradas automáticas son lugares donde la unidad se detiene seguido, no lugares que alguien definió. Por eso tiene sentido ocultarlas del reporte si nadie las aprobó.

## Criterio de visibilidad

Una parada automática que nadie aprobó se oculta del reporte. La excepción son las paradas automáticas que caen dentro de una **geocerca hecha por una persona**: quedan ligadas a ella y sí se muestran.

Por ejemplo, Pascola en la ruta 325: el sistema creó la parada, pero dentro de la geocerca Pascola que hizo una persona. Con la regla acordada esa parada sí se muestra, porque el lugar lo definió una persona y el sistema solo lo reconoció en la ruta.

## Valores en el código

- Periodo analizado: 60 días (`dias=60`).
- Viajes mínimos para formar una ruta: 3 (`min_viajes=3`).
- Tolerancia de forma entre viajes: 150 m (`TOLERANCIA_FORMA_M`).
- Fin de viaje: 8 min en base (`PARADA_TERMINAL_MIN`), 45 min en cualquier lugar (`CORTE_LARGO_MIN`), 20 min sin GPS (`GAP_MAX_MIN`).
- Detención: velocidad ≤ 3 km/h (`VELOCIDAD_PARADA_KMH`), radio 60 m (`RADIO_DETECCION_PARADA_M`), duración ≥ 30 s (`MIN_DURACION_PARADA_MIN`).
- Descarte: más de 60 m del trazo (`MAX_LATERAL_PARADA_M`) o a menos de 150 m de un extremo (`RADIO_TERMINAL_M`).
- Agrupación de detenciones: 80 m (`RADIO_PARADA_M`).
- Soporte mínimo: 50 % de los viajes (`SOPORTE_PARADA`).
- Radio del punto de control: 80 m en paradas intermedias y 150 m en terminales (`RADIO_PARADA_M`, `RADIO_TERMINAL_M`).

## Referencias

- `elena-pipeline/src/elena/rutas_candidatas.py` y el comando `elena-fuel sugerir-rutas` (`src/elena/cli_fuel.py`).
- `ELENA · Geocercas inteligentes, rutas y puntos de control`.
- `ELENA · Viajes`.
- Chats de `elena` y `elena-pipeline` (diciembre 2026).
