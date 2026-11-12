# Progreso de Caza2R — 5 de noviembre de 2026

## Sprint 3 — consumible y recorrido en el mapa

`PiernaPollo` usa las bases reutilizables `ConsumibleData` y `Consumible`, con datos e icono propios. Aparece junto al punto inicial del mapa. Se recoge con E, ocupa una casilla, pesa 0.5 kg y puede equiparse, soltarse y recuperarse. Mantener clic izquierdo durante un segundo gasta una unidad y cura hasta 25 puntos, limitado por la vida máxima. Soltar antes de tiempo cancela el uso; con vida llena no se gasta.

El modelo y su colisión se redujeron al 30 % (aproximadamente 30 cm); el ajuste de mano compensa la escala del esqueleto y conserva el tamaño del mundo al equiparse. Una barra pequeña bajo la mira muestra el progreso de consumo y desaparece al completar o interrumpir el uso.

`tests/sprint3_recorrido.gd` ejecutó **28 comprobaciones, 0 fallos** sobre `Mapa/main.tscn`: tamaño consistente al equipar, barra de consumo, recogida, lanzamiento y nueva recogida, cancelación y consumo, vida máxima, carga de 25 kg, muerte y recuperación de las 23 pertenencias desde la mochila. `tests/inventario.gd` conserva **87 comprobaciones, 0 fallos**.

La partida manual con ventana sigue pendiente. La simulación real del mapa no evalúa la legibilidad visual de interfaces ni la dispersión del botín entre obstáculos; esos dos puntos requieren observación durante una partida. Las veinte unidades de carne del recorrido se añadieron mediante la API del inventario para probar carga y recuperación, no mediante veinte recogidas manuales.

## Sprint 3 — inventario y recuperación de pertenencias

Estado: **alcance de inventario implementado y verificado mediante pruebas automatizadas, con y sin ventana**. La economía del Sprint 3 no está terminada. Falta una partida manual completa de recolección, carga, muerte y recuperación en el mapa.

La instrucción adicional del propietario reemplaza el lanzamiento individual de armas al morir: la mochila del suelo funciona como cofre y conserva las **23 posiciones completas**, incluidos huecos, armas, recursos y oro. E la abre y cada clic en su contenido recupera una unidad, respetando la capacidad del jugador. El dinero perdido sigue usando el cálculo y objeto físico previos; las reservas de munición permanecen en el jugador.

| Objetivo | Estado | Evidencia o límite |
| --- | --- | --- |
| 20 casillas de mochila y 3 de barra rápida, sin pilas | Implementado y verificado | Un único `Inventario`; la prueba comprueba 23 unidades, rechazo por falta de espacio y vistas de lectura. |
| I para abrir/cerrar, Escape y restauración de controles | Implementado y verificado | Prueba sin ventana y con ventana; cursor capturado al cerrar. `ui_inventario` era una acción de entrada, no existía una escena previa de cuadrícula. |
| Iconos, casillas vacías y movimientos entre secciones | Implementado y verificado | Clic en origen/destino mueve o intercambia; las armas se guardan/equipan sin duplicarse. Captura de las cuadrículas revisada a 1152 × 720. |
| Capacidad de 30 kg y pesos por datos | Implementado y verificado | Carne 1, huesos 0.5, piel 0.5, oro 1, Bat 2, Katana 2.5 y Pistola 1 kg. Peso negativo se convierte en cero. Munición sin casillas ni peso. |
| HUD amarillo y peso como fuente única | Implementado y verificado | `Inventario.peso_total` y señal `peso_cambiado`; admite decimales, muestra causa de penalización. |
| Movimiento normal, penalización y carga máxima | Implementado y verificado | Factor 1 hasta 24 kg; reducción lineal hasta 0 a 30. Caminar/correr mantienen diferencia; sin salto o consumo de carrera estando inmóvil; cámara y gravedad siguen funcionando. |
| Recogida de carne, piel, huesos y oro | Implementado y verificado | Rayo desde cámara, 2 m, mira, primer cuerpo y paredes; E y mensaje contextual. Un fallo de espacio/peso conserva el cuerpo. No hay recogida automática ni doble recogida. |
| Q sobre una casilla propia | Implementado y verificado | Prueba con cursor real; una instancia física por unidad, peso actualizado y casilla vacía sin efecto. Q en juego sigue soltando el arma activa. |
| Armas guardadas y cargadores individuales | Implementado y verificado | Guardar en mochila, tirar durante recarga, recoger y terminar la recarga conserva cartuchos, plazo y reserva. Las escenas y armas existentes se reutilizan. |
| Mochila de muerte como cofre de 23 posiciones | Implementado y verificado | Conserva orden, huecos y ejemplares; recuperación rechazada por espacio/peso conserva el objeto en el cofre. Repetir la muerte o un clic no duplica. |
| Muerte con inventario abierto y caída al vacío | Implementado y verificado | Cierra la interfaz, vacía peso y usa el último suelo pisado para colocar la mochila. |
| Dispersión física de recursos | Implementado y verificado en suelo plano | Impulso limitado solo para recursos; fricción, amortiguación y gravedad reales. Doce cuerpos permanecen a aproximadamente 4 m del origen tras asentarse. Pendientes, choques externos y obstáculos requieren revisión en partida. |
| Comercio, pilas y guardado | Pendiente | Los cofres permanecen durante la sesión; no hay persistencia en disco ni eliminación automática al vaciarlos. La curación con PiernaPollo se incorporó el 5 de noviembre. |

## Arquitectura y ampliación

- `ItemData` conserva identidad, categoría, icono, escena y peso común. Sus datos se duplican por unidad al recoger. El peso no acepta negativos ni valores no finitos. `admite_barra_rapida()` permite que nuevas categorías utilizables sean compatibles sin condicionales por nombre en Player.
- `Inventario` conserva `_items`; índices 0–2 de barra y 3–22 de mochila. `agregar_item`, `quitar_item`, `mover_item` y `transferir_item` son la API de modificación. `items` y `barra_herramientas` son vistas para lectura. `validar_insercion` distingue falta de espacio, peso e incompatibilidad. `peso_total` se calcula a partir de esos mismos ejemplares.
- Las armas priorizan la barra y después la mochila. Los recursos usan solo la mochila. `mover_item` intercambia referencias; `transferir_item` valida el destino antes de retirar el origen. La mano es una representación de la unidad activa, no otra pertenencia.
- `RecursoMundo` sigue siendo `RigidBody3D`. `CatalogoRecursos.datos()` carga los cuatro `.tres` que enlazan las escenas originales y sus iconos. `GeneradorObjetos` conserva la generación compartida y solo limita la dispersión de recursos.
- `InteraccionRecursos` concentra el rayo y el mensaje contextual. Player procesa E antes de la interacción por proximidad cuando hay un recurso/cofre apuntado, incluso si falta capacidad; una pulsación no intenta recoger otra cosa después de fallar.
- `ui_inventario` presenta los datos y pide las operaciones a los componentes. Usa la API de interfaces existente; muestra avisos de rechazo dentro del panel. `hud_jugador` recibe peso por señal. El controlador solo aplica el factor de velocidad, representa el arma y genera el cuerpo al soltar.
- `MochilaMuerte` tiene otra instancia del mismo componente `Inventario` para pertenencias que ya no posee el jugador. La muerte transfiere los ejemplares y sus posiciones; la recuperación valida cercanía, línea de visión, espacio y peso. Cierra la interfaz si el cofre desaparece o queda fuera de alcance. Se intenta recuperar la casilla original y después otra compatible.
- Preparado para objetos futuros mediante `ItemData` y escenas, para otros contenedores con `Inventario`, y para guardado mediante IDs y estado por ejemplar. `precio` y `maximo_pila` siguen disponibles para ampliaciones futuras; no implementan comercio ni apilamiento todavía.

## Archivos de esta implementación

**Creados:**

- `Personajes/Player/ui_inventario.gd` y `ui_inventario.tscn`: panel del jugador y cofre.
- `Personajes/Player/InteraccionRecursos.gd`: detección y recogida por mira.
- `Objetos/Recursos/item_carne.tres`, `item_hueso.tres`, `item_piel.tres`, `item_oro.tres`: datos configurables.
- `Objetos/Recursos/Carne_Icono.svg`, `Hueso_Icono.svg`, `Piel_Icono.svg`, `Oro_Icono.svg`: iconos de recursos.
- `tests/inventario.gd`: pruebas nuevas; Godot generó los `.gd.uid` y `.svg.import` correspondientes.

**Modificados:**

- `Personajes/Inventario.gd`, `Objetos/ItemData.gd`: capacidad, peso, datos por unidad y operaciones compartidas.
- `Personajes/Player/player.gd`, `player.tscn`, `hud_jugador.gd`: controles, UI, peso, movimiento, lanzamiento y muerte.
- `Objetos/Recursos/RecursoMundo.gd`, `CatalogoRecursos.gd`, `Objetos/GeneradorObjetos.gd`: recogida, catálogo de datos y dispersión física.
- `Objetos/Mochila/MochilaMuerte.gd`, `Mochila.tscn`: cofre recuperable con el inventario original.
- `Objetos/Katana/item_katana.tres`: peso actualizado de 1.5 a 2.5 kg. Bat y Pistola ya tenían los pesos requeridos.
- `tests/sprint1.gd`, `tests/combate.gd`: comprobaciones adaptadas a datos propios por ejemplar y a la API del inventario. `tests/sprint2_cierre.gd`: expectativas de muerte actualizadas a las armas dentro del cofre.
- `AGENTS.md`, `PROGRESO.md`, `FLUJO-TRABAJO.md`: contexto, resultados y objetivos del sprint.

Se conservaron los cambios previos del propietario en el mapa, tablas de botín, bala, acción de entrada, carpetas de futuras armas y eliminación de temporales del jugador. No se añadieron armas ni se cambiaron las reservas, los disparos o los números de daño.

## Validación del 16 de octubre

Godot **4.7.2**, ejecutable `C:/Program Files/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe`.

| Prueba | Resultado |
| --- | --- |
| `tests/inventario.gd` sin ventana | **87/87** |
| `tests/inventario.gd` con ventana, OpenGL Compatibility | **89/89**, incluye captura del ratón, cámara y Q bajo el cursor real |
| `tests/sprint1.gd` | **49/49** |
| `tests/vitales.gd` | **43/43** |
| `tests/combate.gd` | **41/41** |
| `tests/pistola.gd` | **49/49** |
| `tests/enemigos.gd` | **25/25** |
| `tests/criaturas.gd` | **42/42** |
| `tests/sprint2_cierre.gd` | **67/67** |
| `tests/criaturas_fisica.gd` | **23/27**; conserva los cuatro fallos previos de persecución entre jaulas |
| Importación/reapertura del editor sin ventana | Correcta tras regenerar el índice local de recursos |
| Mapa durante 600 fotogramas | Correcto; ejecución final sin errores ni avisos |
| `git diff --check` | Sin errores de formato |

La primera importación dentro del entorno restringido no pudo leer varios archivos existentes. Se repitió con acceso autorizado, se retiraron sus temporales y se regeneraron los índices locales de Godot; el arranque final y la prueba con ventana ya no muestran aquellos avisos de UID. No se modificaron UID de recursos existentes.

Ejecución nueva sin ventana:

```powershell
& 'C:/Program Files/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe' --headless --path . --script res://tests/inventario.gd --log-file .godot/sprint3-inventario.log
```

Para comprobar el ratón real, usar el mismo comando sin `--headless`, añadiendo `--rendering-method gl_compatibility --rendering-driver opengl3 --resolution 1152x720`. Esa prueba mueve el cursor, abre/cierra el inventario y termina sola. La captura revisada queda en `.godot/sprint3-mochila.png`; las bitácoras son locales y no se versionan.

## Revisión manual pendiente

1. Jugar en el mapa real: matar criaturas, apuntar al botín en el suelo, recogerlo, guardar armas y soltarlas con Q. Comprobar legibilidad, facilidad de apuntar y comportamiento entre obstáculos.
2. Llenar la carga, comprobar la sensación de caminar/correr y liberar peso. El HUD y los controles ya tienen verificación automatizada; el equilibrio de juego requiere una partida.
3. Morir con pertenencias repartidas, volver al cofre, abrirlo con E y recuperar parcial o totalmente. Revisar la colocación visual de la mochila entre estructuras y junto a otras pertenencias físicas.
4. Revisar la interfaz a otras resoluciones/escalas y con el renderizado habitual del proyecto. La revisión gráfica automatizada usó 1152 × 720 y OpenGL Compatibility.
5. Resolver en una tarea de navegación las cuatro persecuciones que chocan con las jaulas: Triceratops → jugador, Rex → venado, Rex → Triceratops y respuesta defensiva del Triceratops.

---

## Registro histórico — cierre del 15 de octubre de 2026

Las secciones siguientes conservan el estado anterior al inventario del Sprint 3. Las referencias a una mochila vacía, armas sueltas al morir y recogida pendiente fueron reemplazadas por la implementación descrita arriba.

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
