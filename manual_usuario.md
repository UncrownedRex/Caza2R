# Manual de usuario — Caza2R

**Actualizado:** 5 de noviembre de 2026.  
**Alcance:** prototipo actual con combate, inventario, recuperación de pertenencias y PiernaPollo.

## 1. Qué puedes hacer en esta versión

Caza2R permite explorar un escenario 3D, enfrentarte a criaturas, recoger botín, administrar tu carga, usar armas y curarte. Si mueres, puedes volver a buscar la mochila con tus pertenencias. El objetivo práctico de esta versión es probar ese recorrido; todavía no existe un ciclo completo de comercio, días y progreso guardado.

## 2. Cómo iniciar

Si recibiste el proyecto fuente, ábrelo desde `project.godot` con Godot compatible con el proyecto; la versión utilizada en las validaciones registradas es 4.7.2. Espera a que termine la importación y pulsa **F5 (Ejecutar proyecto)** para iniciar el mapa principal. No hay una exportación independiente validada en la documentación actual.

Al entrar, el ratón controla la vista. Cerca del punto inicial encontrarás bate, katana, pistola, PiernaPollo y cajas de munición. Empieza recogiendo un arma con E y comprobando el inventario con I.

**El progreso no se guarda en disco.** Al cerrar o reiniciar la partida no podrás cargar las pertenencias ni las mochilas de la sesión anterior.

## 3. Controles de teclado y ratón

| Control | Acción |
| --- | --- |
| W, A, S, D o flechas | Moverse. |
| Ratón | Girar al personaje y mirar arriba o abajo. |
| Shift + movimiento | Correr mientras haya stamina y la carga lo permita. |
| Espacio | Saltar desde el suelo, con los controles habilitados y sin carga máxima. |
| E | Recoger armas o consumibles cercanos, usar cajas de munición, recoger recursos apuntados o abrir la mochila de muerte apuntada. |
| 1, 2, 3 | Seleccionar una de las tres casillas rápidas. |
| Clic izquierdo | Atacar con el arma equipada. Con PiernaPollo, mantenerlo 1 segundo para consumir. |
| R | Recargar la pistola equipada si hay munición disponible. |
| I | Abrir o cerrar el inventario. |
| Clic dentro del inventario | Seleccionar origen y destino para mover o intercambiar objetos; en la mochila de muerte, recuperar una pertenencia. |
| Q durante el juego | Soltar el objeto de la casilla rápida activa. |
| Q con inventario abierto | Soltar el objeto de tu casilla situada bajo el cursor. |
| Escape | Abrir el panel de juego o cerrar la interfaz activa. |

Abrir un panel libera el cursor y bloquea movimiento, cámara y ataques del jugador. **El mundo continúa funcionando:** no es una pausa global y las criaturas pueden seguir actuando. Al cerrar, se recuperan los controles.

## 4. Información en pantalla

- **Vida:** al llegar a cero, mueres. Se regenera lentamente después de pasar un tiempo sin recibir daño.
- **Stamina:** se utiliza para correr y atacar con armas blancas. Se recupera al descansar; al agotarla debes caminar hasta recuperar suficiente.
- **Peso:** la barra amarilla indica la carga; el máximo es 30 kg.
- **Barra rápida:** muestra tres objetos y resalta el seleccionado.
- **Munición:** con la pistola equipada aparecen cargador, reserva y estado de recarga.
- **Mira y mensajes:** ayudan a apuntar, identificar interacciones y conocer motivos de rechazo. Los impactos confirmados muestran daño.
- **Consumo:** una barra bajo la mira indica el avance al comer PiernaPollo.
- **Dinero:** muestra el saldo provisional; todavía no puede utilizarse para comprar.

## 5. Recoger, organizar y soltar objetos

Para recoger un arma o PiernaPollo, acércate y pulsa E cuando aparezca la indicación. Para recoger carne, huesos, piel u oro, apunta directamente al objeto con la mira a una distancia máxima de **2 metros** y pulsa E. Las paredes y otros cuerpos pueden impedir la interacción.

El inventario tiene **23 casillas: 3 rápidas y 20 de mochila**. Cada unidad ocupa una casilla; no se apilan objetos. Armas y consumibles pueden ocupar casillas rápidas o de mochila; los recursos solo van en la mochila. Para usar un objeto guardado, muévelo a una casilla rápida y selecciónala con 1, 2 o 3.

Pulsa I, haz clic en el objeto y después en el destino compatible. Si está ocupado, se intenta intercambiar su contenido. Si no hay espacio compatible o se superaría el peso máximo, la operación se rechaza sin perder el objeto.

Para soltar algo, pulsa Q con su casilla rápida seleccionada o abre el inventario, coloca el cursor sobre una casilla propia y pulsa Q. El objeto aparece físicamente cerca de ti y puedes volver a recogerlo si tienes capacidad. Soltar no funciona como ataque arrojadizo.

### Peso y movilidad

| Carga | Efecto |
| --- | --- |
| Hasta 24 kg | Velocidad normal. |
| Más de 24 y menos de 30 kg | Caminar y correr se vuelven progresivamente más lentos. |
| 30 kg | No puedes desplazarte voluntariamente ni iniciar un salto. Puedes mirar, abrir el inventario y soltar carga. |
| Más de 30 kg | Se rechaza la recogida o transferencia que excedería el límite. |

Pesos por unidad: carne 1 kg; huesos 0.5 kg; piel 0.5 kg; oro 1 kg; bate 2 kg; katana 2.5 kg; pistola 1 kg; PiernaPollo 0.5 kg. Equipar no duplica el peso. Las reservas de munición no ocupan casillas ni añaden peso.

## 6. Armas y munición

**Bate y katana:** selecciona el arma y pulsa clic izquierdo cerca de una criatura. Cada golpe necesita stamina y tiene una espera; pulsar repetidamente no elimina esa espera. Los golpes no atraviesan obstáculos. Abrir una interfaz, cambiar de objeto, soltarlo o morir cancela un golpe pendiente.

**Pistola:** cada pistola nueva empieza con el cargador vacío. Acércate a la caja de munición de pistola y pulsa E para rellenar la reserva; después usa R. El cargador admite **8 balas**, la reserva hasta **40** y la recarga tarda **1.2 segundos**. Al agotarse el cargador se utiliza la recarga automática si queda reserva. Apunta con la mira y pulsa clic izquierdo para disparar.

Guardar, cambiar, soltar o recuperar la pistola conserva su cargador y recarga. La recarga puede terminar mientras está guardada. Las cajas son reutilizables y no se consumen: cada una llena únicamente su categoría, hasta su límite. Existen reservas de tirador (10), asalto (120), escopeta (30) y pistola (40); disponer de esas cajas no significa que las otras armas estén disponibles para jugar en este mapa.

## 7. Curarte con PiernaPollo

1. Recógela con E y colócala en una casilla rápida.
2. Selecciona esa casilla teniendo la vida por debajo del máximo.
3. Mantén clic izquierdo durante **1 segundo**, hasta completar la barra.

Se consume una unidad y recuperas hasta **25 puntos de vida**, sin superar el máximo. Soltar antes de terminar cancela el uso sin gastar la unidad. Con la vida llena tampoco se consume. La carne del botín es un recurso; no sustituye a este consumible.

## 8. Criaturas y botín

| Criatura | Comportamiento disponible |
| --- | --- |
| Araña | Hostil; ataca de cerca y puede lanzar un proyectil a distancia. |
| Venado | Pasivo; puede huir por ruido o daño. |
| Triceratops | Neutral hasta recibir daño; puede alertar a otros neutrales cercanos. |
| Rex | Hostil al jugador y depredador de otras criaturas. |

Correr genera más ruido que caminar. Al morir, las criaturas dejan botín físico: la araña deja oro y las otras criaturas recursos animales. Los cadáveres desaparecen después de unos 10 segundos; los objetos permanecen en el mundo durante la sesión.

La navegación entre jaulas tiene fallos conocidos: algunas criaturas pueden intentar perseguir a través de una colisión o no alcanzar su objetivo. Ese comportamiento no indica que sean inofensivas.

## 9. Muerte y recuperación

Al morir se cierran las interfaces y, tras la animación y espera de reaparición, vuelves al punto inicial con vida y stamina restauradas. También puedes morir al caer al vacío.

Todas las pertenencias del inventario pasan a una **mochila física**, incluidas armas y recursos; conserva sus casillas y huecos. Las armas no se dispersan por separado. Las reservas de munición permanecen contigo. Pierdes el **20 % del saldo**, redondeado hacia arriba: por ejemplo, de 100 quedan 80.

Para recuperar tus objetos:

1. Regresa al lugar de la muerte. Si fue por caída al vacío, busca en el último suelo pisado.
2. Apunta a la mochila a un máximo de 2 metros y pulsa E.
3. Haz clic en cada pertenencia del cofre para transferirla a tu inventario.

La recuperación requiere espacio y capacidad de peso. Puedes recuperar solo una parte y volver por el resto; lo que no cabe permanece en el cofre. La mochila no desaparece al vaciarse. El panel se cierra si queda fuera de alcance o la mochila desaparece.

El dinero perdido aparece como objeto físico, pero **todavía no se puede recoger**. El oro del inventario es un recurso distinto del saldo. Las mochilas y sus contenidos solo se conservan durante la sesión actual.

## 10. Lo que todavía no puedes hacer

- Comprar, vender o comerciar en la tienda; su estructura está presente, pero no ofrece transacciones.
- Guardar una partida en disco o cargar progreso después de cerrar.
- Apilar varias unidades en una casilla o ampliar las 23 casillas y los 30 kg desde el juego.
- Comer carne del botín o usarla como PiernaPollo.
- Dormir para avanzar días, consultar un resumen diario o completar el ciclo de economía previsto.
- Usar un menú completo de nueva partida, ranuras de guardado y carga; Escape abre un panel básico.
- Pausar todo el mundo al abrir el inventario o el panel de juego.

## 11. Ayuda rápida

| Problema | Qué revisar |
| --- | --- |
| No puedo moverme. | Cierra la interfaz y revisa el peso. Si tienes 30 kg, abre I y suelta algo con Q. |
| No puedo recoger un recurso. | Apunta a menos de 2 m, comprueba obstáculos, espacio en mochila y peso disponible. |
| La pistola no dispara. | Revisa el cargador y la reserva de pistola; usa su caja y pulsa R. |
| No puedo golpear. | Comprueba stamina, arma seleccionada, distancia y que no haya una interfaz abierta. |
| El pollo no se consume. | Equípalo, comprueba que falte vida y mantén clic izquierdo un segundo completo. |
| No recupero un objeto del cofre. | Libera espacio compatible o peso y comprueba que sigas cerca de la mochila. |
| Una criatura se atasca en la jaula. | Es una limitación conocida de navegación; registra el lugar y la criatura. |

Para informar un fallo, anota qué hiciste, qué esperabas, qué ocurrió y si se repite. Puedes utilizar el formato de [pruebas.md](pruebas.md).
