# Progreso de Caza2R — 15 de octubre de 2026

## Sprint 2

Estado: **implementación principal terminada; integración de navegación en las jaulas pendiente**. Esta distinción procede de pruebas sin interfaz, no de una partida visual completa.

| Objetivo | Estado | Evidencia o límite |
| --- | --- | --- |
| Enemigo base, vida, percepción, regreso al origen y navegación general | Completado y verificado | `tests/enemigos.gd` (25) y `tests/criaturas.gd` (42). |
| Araña, venado, Triceratops y Rex con colisiones y distancias propias | Implementado, pendiente de validación | Cargan y actúan; faltan revisión visual y navegación de puertas de jaula. |
| Ataques cuerpo a cuerpo | Completado y verificado | `tests/combate.gd` (41), `tests/enemigos.gd` y `tests/criaturas.gd`. |
| Proyectil enemigo | Completado y verificado | La araña conserva ataque cercano y dispara a distancia; `tests/sprint2_cierre.gd` comprueba instante de ataque, impacto y daño. Aspecto visual pendiente de partida. |
| Pistola, números de daño, munición limitada y HUD | Completado y verificado | `tests/pistola.gd` (49) y `tests/sprint2_cierre.gd` (66). El aviso de daño junto a la mira no se modificó en este cierre. |
| Botín por criatura, impulso, muerte única y cadáver de 10 segundos | Completado y verificado | Una barra de oro para araña; 2, 6 y 12 unidades animales; recursos separados y persistentes. `tests/sprint2_cierre.gd`. |
| Cajas ilimitadas de las cuatro reservas | Completado y verificado | Interacción E, límites 10/120/30/40 y categorías separadas en `tests/sprint2_cierre.gd`. |
| Armas, dinero y mochila al morir el jugador | Completado y verificado | Tres armas conservan su estado, dinero con importe exacto y mochila persistente en `tests/sprint2_cierre.gd`. La mochila todavía no contiene recursos porque aún no se pueden recoger. |
| Señales básicas de daño y muerte | Completado y verificado | Barras de vida, número de daño del jugador, animaciones de muerte y mensajes. No se añadió sonido. |
| Persecución y caza desde las jaulas del mapa | Pendiente o incompleto | `tests/criaturas_fisica.gd`: 4 fallos de 27. La malla de navegación plana no incorpora las paredes ni la puerta; Triceratops y Rex persiguen objetivos exteriores contra la colisión del recinto. |

## Arquitectura incorporada

- `CatalogoRecursos` identifica escenas de carne, hueso, piel, oro y dinero. `RecursoMundo` almacena tipo y cantidad; no ofrece recogida.
- Cada criatura tiene un `TablaBotin` con `BotinOpcion` y pesos editables. `Enemigo._morir()` llama una sola vez a `GeneradorObjetos`, que también sirve para armas y dinero soltados por el jugador. El botín se añade a la escena del mapa, fuera del cadáver.
- `MunicionJugador` almacena reservas por categoría. `ArmaFuegoData` conserva en cada ejemplar el cargador y la recarga pendiente. La recarga aparta munición al iniciarse y concluye aunque el arma esté guardada o tirada.
- `MochilaMuerte` reutiliza la escena y modelo ya presentes. Su `contenido_recursos` es un diccionario estructurado vacío preparado para un inventario de recursos futuro. Una muerte en el vacío usa el último punto de suelo para dejar los objetos accesibles.

## Validación realizada

Godot 4.7.2 sin ventana: `sprint1` 48/48, `vitales` 43/43, `combate` 41/41, `pistola` 49/49, `enemigos` 25/25, `criaturas` 42/42 y `sprint2_cierre` 66/66. `criaturas_fisica` terminó con 23/27; sus cuatro fallos están en la tabla anterior. El mapa arrancó 600 fotogramas sin errores de carga. Las pruebas cubren lógica y físicas; queda comprobar en una partida la legibilidad y posición de cajas, botín, mochila y proyectil.

## Preparación del Sprint 3

Las escenas físicas y los tipos de recurso ya están identificados. La futura mochila funcional podrá almacenar cantidades por tipo en `contenido_recursos`; su apertura, transferencia y desaparición al vaciarse todavía no existen. La recogida de recursos, las pilas, el peso, el comercio y la recuperación de la mochila quedan para el siguiente sprint. Antes de ampliar las zonas de caza, la navegación de los recintos necesita una ruta real por las puertas o un ajuste deliberado de los puntos de aparición.
