# Reporte de pruebas básicas de beta test — Caza2R

**Fecha de elaboración:** 5 de noviembre de 2026.  
**Versión evaluada:** prototipo actual con combate, inventario, mochila recuperable y consumible de curación.  
**Tipo de reporte:** recopilación de resultados registrados y guía de pruebas básicas para participantes de beta.

## 1. Objetivo y alcance

Revisar que el jugador pueda moverse, usar armas, recoger y administrar objetos, curarse, morir y recuperar sus pertenencias. El alcance corresponde a lo implementado; no certifica una beta completa ni el ciclo futuro de comercio, días y guardado.

Este documento se elaboró revisando el código, las escenas, las pruebas y [PROGRESO.md](PROGRESO.md). **No se ejecutaron nuevas pruebas ni una partida manual al redactarlo.** Los resultados siguientes son antecedentes documentados, con sus fechas; los casos manuales propuestos permanecen pendientes.

## 2. Entorno y evidencia disponible

- Proyecto Godot, escena principal `Mapa/main.tscn`, física Jolt y renderizado configurado para Windows con D3D12.
- Validación registrada del 16 de octubre: Godot 4.7.2, pruebas sin ventana y pruebas de inventario con ventana a 1152 × 720 usando OpenGL Compatibility.
- Registro del 5 de noviembre: recorrido automatizado sobre el mapa real y comprobaciones de inventario. Una simulación automatizada no sustituye la observación de una persona jugando.
- No se dispone aquí de una evaluación de rendimiento con equipo objetivo ni de una exportación de Windows validada fuera del editor.

## 3. Resultados registrados

| Fecha del registro | Prueba | Comprobaciones aprobadas | Cobertura principal |
| --- | --- | --- | --- |
| 16/10/2026 | `tests/sprint1.gd` | 49/49 | Equipamiento, iconos, entradas e interfaces. |
| 16/10/2026 | `tests/vitales.gd` | 43/43 | Vida, stamina, muerte, penalización y vacío. |
| 16/10/2026 | `tests/combate.gd` | 41/41 | Golpes, alcance, obstáculos y cancelación. |
| 16/10/2026 | `tests/pistola.gd` | 49/49 | Disparo, cargador, recarga, HUD y estado del arma. |
| 16/10/2026 | `tests/enemigos.gd` | 25/25 | Enemigo base, daño, navegación y vida. |
| 16/10/2026 | `tests/criaturas.gd` | 42/42 | Animaciones, ruido, huida y agresión. |
| 16/10/2026 | `tests/sprint2_cierre.gd` | 67/67 | Botín, cadáveres, cajas, proyectil y muerte. |
| 16/10/2026 | `tests/criaturas_fisica.gd` | 23/27 | Movimiento físico y encuentros; cuatro fallos conocidos. |
| 16/10/2026 | `tests/inventario.gd` con ventana | 89/89 | Inventario, cursor real, cámara y Q sobre casillas. |
| 05/11/2026 | `tests/inventario.gd` sin ventana | 87/87 | Casillas, peso, recogida, recarga y recuperación. |
| 05/11/2026 | `tests/sprint3_recorrido.gd` | 28/28 | Consumible, barra de uso, carga de 25 kg, muerte y recuperación. |

No se suman estos resultados como una única ejecución: corresponden a fechas y modalidades distintas y parte de la cobertura se repite. En el recorrido automatizado, las veinte unidades de carne se incorporaron mediante la API del inventario, no mediante veinte recogidas manuales.

## 4. Casos básicos para una sesión de beta test

**Estado de todos los casos de esta tabla: pendiente de ejecución manual.** Preparar una sesión nueva y registrar el equipo, resolución y versión probada. Usar los controles del [manual de usuario](manual_usuario.md).

| ID | Caso y pasos | Resultado esperado |
| --- | --- | --- |
| BT-01 | Iniciar el proyecto; caminar con WASD, girar con el ratón y saltar con Espacio estando en el suelo. | El mapa carga, la cámara responde y el jugador se mueve sin quedar bloqueado. |
| BT-02 | Correr con Shift y dirección; detenerse y esperar. | La stamina baja al correr, se recupera tras descansar y Shift estando quieto no la gasta. Al agotarse, se camina hasta recuperar el umbral. |
| BT-03 | Acercarse al bate, katana y pistola; pulsar E y seleccionar con 1, 2 y 3. | Se recogen si hay capacidad; aparecen iconos y el objeto seleccionado se muestra en la mano. |
| BT-04 | Golpear una criatura cercana con bate o katana; repetir y probar con un obstáculo delante. | Hay daño confirmado y gasto de stamina; se respeta el intervalo entre golpes y no se daña a través del obstáculo. |
| BT-05 | Recoger la pistola, usar E en su caja de munición, recargar con R y disparar. | La pistola nueva comienza vacía; el cargador admite 8 balas y la reserva hasta 40. La recarga tarda 1.2 s y el disparo consume una bala. |
| BT-06 | Iniciar recarga, guardar la pistola en la mochila y volver a equiparla; después tirarla y recogerla. | Se conservan cargador y recarga; no aparecen municiones duplicadas. |
| BT-07 | Derrotar una criatura; apuntar a su botín a menos de 2 m y pulsar E. Repetir detrás de una pared. | Se recoge una unidad por interacción válida; la pared bloquea la recogida. El recurso permanece si falta capacidad. |
| BT-08 | Abrir I; pulsar una casilla ocupada y luego otra compatible; intentar poner un recurso en la barra rápida. | Se mueve o intercambia el objeto sin duplicarlo; los recursos solo se admiten en la mochila. |
| BT-09 | Reunir carga suficiente para superar 24 kg; intentar llegar a 30 kg y recoger más. | Disminuye la velocidad por encima de 24 kg; a 30 kg no hay desplazamiento voluntario ni salto. Se rechaza exceder la capacidad. Si faltan objetos para prepararlo, registrar el caso como no ejecutado. |
| BT-10 | Con I abierto, situar el cursor sobre un objeto propio y pulsar Q; cerrar el inventario. | Se suelta una unidad física, baja el peso y vuelve la movilidad si había sobrecarga. Q sobre una casilla vacía no hace nada. |
| BT-11 | Recoger PiernaPollo y equiparla con vida reducida; mantener clic izquierdo 1 s. Probar también soltando antes y con vida llena. | La barra muestra progreso; completar cura hasta 25 y consume una unidad. Cancelar o tener vida llena no consume. |
| BT-12 | Abrir inventario y menú con Escape; intentar moverse o atacar; cerrar. | Las interfaces liberan el cursor y bloquean controles del jugador; al cerrar se recuperan. El mundo sigue activo. |
| BT-13 | Morir con objetos en ambas secciones y huecos; regresar a la mochila, apuntar y pulsar E; recuperar por clic. | Se reaparece en el punto inicial con vida y stamina restauradas. El cofre conserva posiciones y estado de objetos; se recuperan según espacio y peso. Las reservas de munición permanecen. |
| BT-14 | Revisar saldo antes y después de morir. | Se descuenta el 20 %, redondeado hacia arriba, una sola vez. Con saldo 100 quedan 80. El dinero perdido aparece físicamente, pero su recogida no está implementada. |
| BT-15 | Observar venado, Triceratops, Rex y araña desde posiciones seguras; probar ruido, agresión y persecución. | El venado huye; el Triceratops responde al daño; Rex y araña son hostiles. Registrar bloqueos en jaulas como incidencia conocida. |
| BT-16 | Recorrer zonas con botín y obstáculos; revisar HUD e inventario a la resolución del participante. | Textos e iconos legibles, objetos localizables y sin bloqueos de interacción. Documentar cualquier problema visual o físico. |

## 5. Incidencias y límites conocidos

| ID | Situación registrada | Impacto y seguimiento |
| --- | --- | --- |
| NAV-01 | Triceratops → jugador a través de las jaulas. | Puede perseguir contra una colisión; pendiente de corregir navegación. |
| NAV-02 | Rex → venado a través de las jaulas. | La caza puede quedar bloqueada por el recinto. |
| NAV-03 | Rex → Triceratops a través de las jaulas. | El depredador puede no alcanzar a la presa. |
| NAV-04 | Respuesta defensiva del Triceratops entre recintos. | La defensa puede fallar por la ruta disponible. |
| VIS-01 | Partida manual completa y revisión en otras resoluciones pendientes. | Falta validar comodidad, legibilidad y dispersión entre obstáculos; no es un defecto visual confirmado. |

El comercio, el guardado/carga, las pilas, los días y el descanso en casa están fuera del alcance funcional actual. Su ausencia es una función pendiente, no un resultado aprobado de pruebas. El contenido del mundo y las mochilas solo persiste durante la sesión.

## 6. Criterio de cierre y dictamen

Los registros respaldan la lógica básica de combate, inventario, curación y recuperación. **La validación manual básica sigue abierta** y la navegación presenta cuatro fallos conocidos; no procede declarar terminada la beta completa.

Para cerrar esta revisión básica se necesita ejecutar los casos aplicables, registrar los no ejecutados con su motivo, corregir los fallos que bloqueen el recorrido y repetir sus casos afectados. Rendimiento, exportación y ciclo completo de juego requieren validaciones adicionales.

## 7. Formato de registro para participantes

- **Participante / fecha:**
- **Versión o commit / forma de inicio (editor o exportación):**
- **Equipo, sistema operativo y resolución:**
- **Caso BT / resultado (aprobado, fallido o no ejecutado):**
- **Pasos realizados y condiciones iniciales:**
- **Resultado esperado / resultado observado:**
- **Frecuencia e impacto:**
- **Captura o video, si se dispone de ellos:**

## 8. Referencias

- [PROGRESO.md](PROGRESO.md): fechas, resultados y revisión manual pendiente.
- [FLUJO-TRABAJO.md](FLUJO-TRABAJO.md): alcance implementado y trabajo futuro.
- [tests](tests/): scripts de comprobación automatizada.
- [Manual de usuario](manual_usuario.md): instrucciones de juego de esta versión.
