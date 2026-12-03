# Manual de usuario — Caza2R

**Actualizado:** 21 de noviembre de 2026.
**Alcance:** prototipo con tres zonas de peligro, descanso y días, comercio, pueblo seguro, casa, audio, combate, inventario y recuperación de pertenencias.

## 1. Qué puedes hacer en esta versión

Caza2R permite explorar tres zonas de peligro creciente, combatir, recoger botín, administrar tu carga, usar armas y curarte. Puedes comerciar, regresar a Casa6 y dormir para cerrar el día y ver tu resumen. Si mueres, puedes recuperar la mochila con tus pertenencias. Las partidas nuevas empiezan en Día 1. Puedes guardar en el pueblo y continuar después de cerrar el juego.

## 2. Cómo iniciar

En la versión portátil de Windows x64, extrae el ZIP completo y abre **Caza2R.exe**. Conserva el ejecutable y los demás archivos en la misma carpeta.

Para jugar desde el código fuente, abre `project.godot` con **Godot 4.7.2 .NET** y un SDK .NET compatible con .NET 8. Espera la importación, compila la solución Caza2R y pulsa **F5**. El juego abre su menú principal. Desde la terminal también puedes compilar con `dotnet build Caza2R.sln`.

El proyecto incluye Terrain3D 1.1.0 en `addons/terrain_3d/`; conserva el complemento y las regiones del mapa al copiarlo. Usa el renderizado habitual configurado en el proyecto para revisar el terreno. Al entrar, el ratón controla la vista. Empiezas dentro del pueblo en `(-160, 0.05, 340)`, mirando hacia los suministros y la salida. Bate, katana, pistola, Escopeta, AK-47, Rifle, PiernaPollo y las cuatro cajas están a menos de 9 m. Al morir regresas a ese inicio o a la casa si ya la activaste durante esta sesión. Recoge un arma con E cuando estés a su alcance y comprueba el inventario con I.

**Nueva partida** permite elegir una de tres ranuras. La creación guarda el comienzo del Día 1. Al entrar, pulsa **E** cerca de un arma de los suministros y sal del pueblo a cazar. Elige **Continuar** para abrir la partida válida más reciente, o **Cargar partida** para elegir por día y fecha. Las fechas se muestran en UTC. Una ranura ocupada pide confirmación antes de reemplazarla.

Para guardar, regresa al pueblo y abre **Escape → Guardar partida**, o usa **Guardar partida** en Casa6. Confirma el guardado antes de salir. Dormir y guardar son acciones independientes. Si el archivo principal está dañado, **Cargar partida → Recuperar respaldo** muestra el día de la copia disponible y pide confirmación. El progreso posterior a esa copia puede perderse.

Al cargar apareces en el pueblo o en la entrada de la casa que activaste. Conservas tus casillas, arma, munición, dinero y jornada. Las mochilas de muerte, incluso vacías, y su dinero permanecen en el campo. Las criaturas se repueblan gradualmente. Los cadáveres, el botín suelto y los objetos que tiraste fuera de las mochilas desaparecen. Recoge lo que quieras conservar antes de guardar.

En **Configuración** puedes ajustar el volumen general, música, ambiente y efectos. Las preferencias se comparten entre las tres ranuras. Usa el ratón o Tab, flechas, Intro y Escape para navegar.

## 3. Controles de teclado y ratón

| Control | Acción |
| --- | --- |
| W, A, S, D o flechas | Moverse. |
| Ratón | Girar al personaje y mirar arriba o abajo. |
| Shift + movimiento | Correr mientras haya stamina y la carga lo permita. |
| Espacio | Saltar desde el suelo, con los controles habilitados y sin carga máxima. |
| E | Recoger objetos/dinero apuntados, usar cajas, abrir mochilas, comerciar con NPC cercanos o activar la casa. |
| 1, 2, 3 | Seleccionar una de las tres casillas rápidas. |
| Clic izquierdo | Atacar con el arma equipada. Con PiernaPollo, mantenerlo 1 segundo para consumir. |
| Clic derecho mantenido | Activar el zoom y la mira de francotirador con el Rifle equipado. Soltar para volver a la vista normal. |
| R | Recargar el arma de fuego equipada si hay munición disponible. |
| I | Abrir o cerrar el inventario. |
| Clic dentro del inventario | Seleccionar origen y destino para mover o intercambiar objetos; en la mochila de muerte, recuperar una pertenencia. |
| Q durante el juego | Soltar el objeto de la casilla rápida activa. |
| Q con inventario abierto | Soltar el objeto de tu casilla situada bajo el cursor. |
| Escape | Abrir la pausa, regresar un nivel en el menú o cerrar la interfaz activa. |

**Escape pausa el mundo**, incluidas las criaturas, los disparos pendientes, las recargas y la aparición de encuentros. El inventario, el comercio y la casa permiten que el mundo siga funcionando mientras están abiertos. Escape los cierra primero. Pulsa Escape de nuevo para pausar.

## 4. Información en pantalla

- **Vida:** al llegar a cero, mueres. Se regenera lentamente después de pasar un tiempo sin recibir daño.
- **Stamina:** se utiliza para correr y atacar con armas blancas. Se recupera al descansar; al agotarla debes caminar hasta recuperar suficiente.
- **Peso:** la barra amarilla indica la carga; el máximo es 30 kg.
- **Barra rápida:** muestra tres objetos y resalta el seleccionado.
- **Munición:** con un arma de fuego equipada aparecen cargador, reserva y estado de recarga.
- **Mira y mensajes:** ayudan a apuntar, identificar interacciones y conocer motivos de rechazo. Los impactos confirmados muestran daño.
- **Consumo:** una barra bajo la mira indica el avance al comer PiernaPollo.
- **Dinero:** saldo para comprar armas, munición y suministros. El oro físico sigue siendo un recurso vendible.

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

Pesos por unidad: carne 1 kg; huesos 0.5 kg; piel 0.5 kg; oro 1 kg; bate 2 kg; katana 2.5 kg; pistola 1 kg; Escopeta 3.5 kg; AK-47 4 kg; Rifle 4.5 kg; PiernaPollo 0.5 kg. Equipar no duplica el peso. Las reservas de munición no ocupan casillas ni añaden peso.

## 6. Armas y munición

**Bate y katana:** selecciona el arma y pulsa clic izquierdo cerca de una criatura. Cada golpe necesita stamina y tiene una espera; pulsar repetidamente no elimina esa espera. Los golpes no atraviesan obstáculos. Abrir una interfaz, cambiar de objeto, soltarlo o morir cancela un golpe pendiente.

**Pistola:** cada pistola nueva empieza con el cargador vacío. Acércate a la caja de munición de pistola y pulsa E para rellenar la reserva; después usa R. El cargador admite **8 balas**, la reserva hasta **40** y la recarga tarda **1.2 segundos**. Al agotarse el cargador se utiliza la recarga automática si queda reserva. Apunta con la mira y pulsa clic izquierdo para disparar.

**Escopeta, AK-47 y Rifle:** también empiezan descargadas. Usa E junto a la caja correspondiente y R para cargar. Escopeta consume munición de escopeta y dispara ocho perdigones por cartucho; AK-47 usa asalto y permite mantener clic izquierdo para disparar automáticamente; Rifle usa tirador y permite mantener clic derecho para ver por su mira con zoom. Puedes disparar con clic izquierdo mientras apuntas. Soltar clic derecho, cambiar o soltar el rifle, abrir una interfaz, perder el foco de la ventana o morir cierra el visor.

| Arma | Munición | Cargador | Reserva máxima | Recarga |
| --- | --- | --- | --- | --- |
| Pistola | Pistola | 8 | 40 | 1.2 s |
| Escopeta | Escopeta | 6 | 30 | 2.6 s |
| AK-47 | Asalto | 30 | 200 | 2.4 s |
| Rifle | Tirador | 1 | 15 | 2.8 s |

Guardar, cambiar, soltar o recuperar cualquier arma de fuego conserva su cargador y recarga. La recarga puede terminar mientras está guardada; al agotar el cargador se inicia automáticamente si queda reserva. Las cajas son reutilizables y no se consumen: cada una llena únicamente su categoría, hasta su límite.

Las reservas empiezan vacías; los valores de la tabla son capacidades, no munición concedida al comenzar. El Rifle necesita recargar después de cada bala. Con zoom, su retícula y el disparo comparten la referencia ligeramente desplazada a la izquierda. El AK queda un poco más abajo en pantalla.

## 7. Curarte con PiernaPollo

1. Recógela con E y colócala en una casilla rápida.
2. Selecciona esa casilla teniendo la vida por debajo del máximo.
3. Mantén clic izquierdo durante **1 segundo**, hasta completar la barra.

Se consume una unidad y recuperas hasta **25 puntos de vida**, sin superar el máximo. Soltar antes de terminar cancela el uso sin gastar la unidad. Con la vida llena tampoco se consume. La carne del botín es un recurso; no sustituye a este consumible.

## 8. Criaturas y botín

Desde el ajuste de rendimiento del 21 de noviembre el mapa se puebla gradualmente con un objetivo de **60 criaturas**, elegidas entre las 14 especies disponibles. Las pequeñas son más frecuentes. Al desaparecer definitivamente un cadáver se espera al menos 2 segundos antes de generar un reemplazo en otra ubicación válida.

Fuera del pueblo, el HUD identifica la zona de peligro. Al salir estás en **Zona 1 · Praderas del pueblo**, con animales pasivos, neutrales y Arañas. Avanzando hacia el centro y el norte aparecen **Zona 2 · Tierras centrales** y **Zona 3 · Frontera norte**, con más hostiles, Velociraptor y finalmente mayor presencia de Rex. Lleva mejor equipo, munición y curación. Las zonas no son jaulas: las criaturas pueden desplazarse entre ellas.

Las criaturas lejanas permanecen visibles y conservan su vida y posición, pero quedan inmóviles para ahorrar procesamiento. Se activan al acercarte a 100 m y se congelan al alejarte más de 110 m. Para reducir trabajo gráfico, los modelos gestionados dejan de dibujarse más allá de 180 m y las barras a 45 m; sus cuerpos y pertenencias conservan su estado. Los cadáveres siguen desapareciendo aunque te alejes. La Avispa vuela aproximadamente a 3 m sobre el suelo; Rex, Triceratops, Brontosaurio y Estegosaurio conservan su paso especial por obstáculos ambientales.

| Criatura | Comportamiento disponible |
| --- | --- |
| Araña | Hostil; ataca de cerca y puede lanzar un proyectil a distancia. |
| Venado | Pasivo; puede huir por ruido o daño. |
| Triceratops | Neutral hasta recibir daño; puede alertar a otros neutrales cercanos. |
| Rex | Hostil al jugador y depredador de otras criaturas. |

Correr genera más ruido que caminar. Al morir, las criaturas dejan botín físico: la araña deja oro y las otras criaturas recursos animales. Los cadáveres desaparecen después de unos 10 segundos; los objetos permanecen en el mundo durante la sesión.

La navegación ya sigue el relieve y los obstáculos, con suelo físico también lejos de la cámara. Las pruebas actuales cubren huida, defensa y caza. Si detectas un atasco, registra el lugar, la especie y el obstáculo; los pasos estrechos requieren especial atención con dinosaurios grandes.

## 9. Muerte y recuperación

Al morir se cierran las interfaces y, tras la animación y espera de reaparición, vuelves al punto inicial con vida y stamina restauradas. También puedes morir al caer al vacío.

Todas las pertenencias del inventario pasan a una **mochila física**, incluidas armas y recursos; conserva sus casillas y huecos. Las armas no se dispersan por separado. Las reservas de munición permanecen contigo. Pierdes el **20 % del saldo**, redondeado hacia arriba: por ejemplo, de 100 quedan 80.

Para recuperar tus objetos:

1. Regresa al lugar de la muerte. Si fue por caída al vacío, busca en el último suelo pisado.
2. Apunta a la mochila a un máximo de 2 metros y pulsa E.
3. Haz clic en cada pertenencia del cofre para transferirla a tu inventario.

La recuperación requiere espacio y capacidad de peso. Puedes recuperar solo una parte y volver por el resto; lo que no cabe permanece en el cofre. La mochila no desaparece al vaciarse. El panel se cierra si queda fuera de alcance o la mochila desaparece.

El dinero perdido aparece como objeto físico: apúntalo a menos de 2 m y pulsa E para recuperar su importe exacto una sola vez. No ocupa casillas ni peso. El oro del inventario es un recurso distinto del saldo: se convierte en dinero únicamente al venderlo. Las mochilas, pertenencias y punto elegido de casa solo se conservan durante la sesión actual.

### Pueblo, casa y comercio

Acércate a **Traficante** para comprar armas y paquetes de munición, o a **Granjero** para comprar PiernaPollo y vender carne, huesos, piel u oro. Pulsa E cuando aparezca la indicación. El panel muestra saldo, carga, precios, contenido disponible y cantidades de venta. Puedes vender varias unidades del mismo recurso con el selector. Los puestos tienen existencias ilimitadas; cada compra entrega una unidad o un paquete de reserva. Si falta dinero, peso o espacio compatible, se conserva todo sin cobrar. La munición se rechaza si no cabe el paquete completo.

La PiernaPollo cuesta $10. El Granjero paga $8 por carne, $4 por huesos, $6 por piel y $40 por oro. El puesto del caballo compra únicamente oro y paga $50 por barra. El resto de los precios figura en el catálogo. Escape y el botón cierran el panel. I cambia al inventario. Alejarte del NPC cierra el comercio. Un doble clic rápido no procesa dos operaciones.

La zona segura cubre el interior de la muralla, incluidos suministros, puestos y casas. Allí las criaturas dejan de perseguirte y no pueden dañarte, incluso con proyectiles ya lanzados. Al salir vuelve el peligro habitual. No dependas de esta protección fuera del pueblo.

La **Casa del cazador** está en la entrada de Casa6, indicada por su cartel, cerca de **(-172.8, 0.05, 364)**. E fija tu reaparición allí para esta sesión y abre el refugio. Pulsa **Dormir y finalizar el día** para ver bajas, recursos recogidos, dinero ganado, gastado y recuperado, y comenzar el siguiente día. Continuar/Escape cierra el resumen. El día solo cambia al dormir; el tiempo transcurrido no lo adelanta.

Dormir conserva pertenencias, saldo, reservas y equipamiento. La vida sigue su regeneración habitual. Los encuentros antiguos lejanos se renuevan poco a poco; los cercanos se conservan hasta que te alejas. Cadáveres mantienen su tiempo y el botín y las mochilas permanecen, incluso vacías, durante la sesión. Volver a recoger un recurso propio no lo añade de nuevo al resumen. El dinero de muerte recuperado aparece aparte de los ingresos. Usa Guardar partida para conservar ese progreso en disco.

### Música y sonidos

El bosque se oye continuamente de fondo. Fuera del pueblo se mezclan cinco canciones sin repetición consecutiva; dentro suena la música del castillo, con transición suave. Caminando/corriendo en suelo hay pasos; disparar y comenzar una recarga válida usan el sonido propio de cada arma. Compras, ventas y recuperación monetaria usan una sola confirmación con SonidoVenta.ogg. No hay música de alerta activa en esta fase.

## 10. Lo que todavía no puedes hacer

- Apilar varias unidades en una casilla o ampliar las 23 casillas y los 30 kg desde el juego.
- Comer carne del botín o usarla como PiernaPollo.
- Guardar en el bosque o regresar a la posición exacta del combate al cargar.

## 11. Ayuda rápida

| Problema | Qué revisar |
| --- | --- |
| No puedo moverme. | Cierra la interfaz y revisa el peso. Si tienes 30 kg, abre I y suelta algo con Q. |
| No puedo recoger un recurso. | Apunta a menos de 2 m, comprueba obstáculos, espacio en mochila y peso disponible. |
| El arma de fuego no dispara. | Revisa el cargador y la reserva de su categoría; usa su caja y pulsa R. |
| No puedo golpear. | Comprueba stamina, arma seleccionada, distancia y que no haya una interfaz abierta. |
| El pollo no se consume. | Equípalo, comprueba que falte vida y mantén clic izquierdo un segundo completo. |
| No recupero un objeto del cofre. | Libera espacio compatible o peso y comprueba que sigas cerca de la mochila. |
| Una criatura se atasca en el terreno o un edificio. | Registra coordenadas, obstáculo y criatura para revisar esa ruta concreta. |

Para informar un fallo, anota qué hiciste, qué esperabas, qué ocurrió y si se repite. Puedes utilizar el formato de [pruebas.md](pruebas.md).
