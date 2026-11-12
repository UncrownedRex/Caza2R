# Recomendaciones — beta jugable de Caza2R

Plan propuesto desde el **8 de octubre hasta el 18 de noviembre de 2026**: seis sprints de siete días. Basado en el análisis del repositorio; las metas son propuestas, no funciones ya implementadas. Su viabilidad depende del tiempo disponible: si hay retrasos, reducir variedad y decoración antes que eliminar sistemas esenciales.

## Objetivo y alcance de la beta

Completar este ciclo: **iniciar o cargar partida → salir del pueblo → combatir → recoger botín → regresar → vender y comprar → dormir → ver el resumen del día → repetir**.

Alcance recomendado: un jugador, un mapa continuo con pueblo y tres zonas de peligro, casa para descansar, dos tiendas sencillas, tres ranuras de guardado, vida y stamina, tres espacios de acceso rápido y mochila por peso. Contenido inicial: bate, pistola y arco; un consumible de curación; carne, piel y huesos como recursos; un animal, un monstruo y un dinosaurio. Uno de los enemigos tendrá ataque de proyectil. Los modelos existentes sirven como punto de partida.

El mapa debe sentirse amplio mediante recorridos y zonas diferenciadas; empezar con un terreno sencillo y ampliarlo después de probar navegación y rendimiento. Posponer multijugador, construcción, domesticación, fabricación compleja, mundo procedural y catálogo completo de criaturas. Son expansiones posteriores a esta beta.

## Reutilización de código recomendada

Conservar el trabajo del bate como base de recogida, equipamiento y lanzamiento. Separar progresivamente esas responsabilidades del ataque específico y del script del jugador.

| Sistema | Código compartido | Diferencias por datos o comportamiento |
| --- | --- | --- |
| Objetos | Ampliar `ItemData` con ID estable, categoría, peso, precio y máximo por pila; conservar `ItemMundo` para recoger y tirar. | Modelo, icono, peso y tamaño visual en recursos `.tres`. Cantidad y estado de cada ejemplar separados de la definición compartida. |
| Armas y utilizables | Base con una operación común de uso, requisitos, tiempo entre usos y señales de resultado. | Ataque cuerpo a cuerpo, disparo y consumible implementan esa operación. Daño, alcance, munición y transformación en la mano se configuran por objeto. |
| Enemigos | Base con vida, detección, estados de IA, navegación, muerte y botín. | Recurso de especie para modelo, escala, colisión, velocidad y estadísticas; comportamiento de ataque intercambiable para mordida, ácido o piedra. |
| Jugador | Componentes pequeños para salud, stamina e inventario; HUD actualizado mediante señales. | El controlador conserva movimiento y cámara, y consulta los componentes para restricciones y acciones. |
| Partida | Gestores de guardado, día y aparición con responsabilidades separadas. | Catálogos de objetos, zonas y tiendas configurados mediante datos. |

Usar polimorfismo cuando cambie la conducta; usar datos cuando solo cambien estadísticas o apariencia. Evitar un script por especie y grandes condicionales por nombre. No hace falta construir un framework: primero dos variantes funcionales que demuestren que la base se reutiliza.

Decisión implementada el 16 de octubre: un único `Inventario` con 23 casillas (3 rápidas + 20 de mochila), una unidad por casilla y capacidad de 30 kg. El peso incluye la unidad equipada una sola vez. Las armas pueden pasar entre secciones; los recursos solo ocupan mochila. Menos de 24 kg permite velocidad normal; desde 24 hasta 30 se aplica un factor lineal a caminar y correr, conservando su diferencia. A 30 kg no hay desplazamiento voluntario ni salto, pero siguen cámara, gravedad e inventario. Se rechaza cualquier recogida que supere 30 kg. Las reservas de munición no usan casillas ni peso y conservan sus límites actuales. Las pilas quedan pospuestas por indicación del propietario.

## Sprints semanales

### Sprint 1 · 8–14 de octubre — base reutilizable y jugador

- [x] Corregir iconos del HUD, asignación de `datos_item` al equipar y bandera `esta_equipado`; mover el ajuste de mano a datos de cada objeto.
- [x] Usar acciones de entrada para los tres espacios. Al abrir interfaces, liberar el ratón y bloquear ataques y movimiento según corresponda.
- [x] Incorporar vida, stamina, sus barras y regeneración; correr y atacar consumen stamina. Definir muerte y retorno a la casa con una penalización sencilla, por ejemplo perder parte del dinero. Por ahora la casa es el punto inicial del jugador; caer al vacío también causa muerte.
- [x] Ampliar los datos de objetos y separar inventario/estadísticas del controlador sin reescribir todo el proyecto.
- [x] Hacer que el bate aplique daño con alcance y tiempo entre golpes; un mismo golpe no debe dañar varias veces al mismo objetivo. Daño: 20; animación común de armas blancas: `CharacterArmature|Sword_Slash`. Validado con receptores de prueba; los enemigos jugables se incorporarán en el sprint 2.

**Entrega verificable:** recoger, equipar, usar y tirar el bate; dañar un objetivo de prueba; agotar y recuperar stamina; morir y reaparecer sin bloquear la partida.

### Sprint 2 · 15–21 de octubre — combate y enemigos

- [x] Crear enemigo base con estados: inactivo/patrulla, persecución, ataque, regreso y muerto. Incorporar navegación y límite de persecución.
- [x] Integrar un animal, un monstruo y un dinosaurio mediante escenas que reutilicen la base. Las cuatro criaturas cargan y tienen colisiones y distancias propias; falta resolver las rutas entre las jaulas del mapa y los objetivos exteriores.
- [x] Implementar ataques cuerpo a cuerpo y un ataque de proyectil enemigo. La araña usa un proyectil a distancia y conserva el golpe cercano.
- [x] Añadir la pistola mediante `ArmaFuego` y `ArmaFuegoData`: disparo inmediato, bala visual compartida, cargador de 8 por ejemplar y recarga automática o con R de 1.2 segundos. Las armas nuevas empiezan descargadas; las reservas limitadas están separadas por categoría y se rellenan con cuatro cajas del spawn. El cañón sigue la mira y el HUD muestra cargador y reserva solo con arma de fuego equipada. Los impactos conservan el aviso de daño; `tests/pistola.gd` pasa 49 comprobaciones.
- [x] Generar botín físico una sola vez al morir, eliminar cadáveres tras 10 segundos y conservar señales visuales básicas de daño y muerte. Las cantidades por criatura y la dispersión se verifican en `tests/sprint2_cierre.gd`.
- [x] Implementar la pérdida de pertenencias y mochila física al morir. En el sprint 3, por ampliación del propietario, las armas pasan a guardarse junto a todo el inventario en la mochila recuperable; el dinero perdido conserva su objeto y cálculo originales.

**Entrega verificable:** pasan las pruebas sin ventana de botín, pistola, combate, vida y proyectil. `tests/criaturas_fisica.gd` conserva cuatro fallos de persecución a través de recintos; la integración de navegación del mapa y la revisión visual en partida siguen pendientes. El estado detallado se registra en `PROGRESO.md`.

### Sprint 3 · 22–28 de octubre — mochila y economía

Avance del **16 de octubre de 2026**: terminado y verificado el alcance solicitado de inventario y recuperación. El sprint completo de economía continúa pendiente.

- [x] Ampliar `Inventario` a 20 espacios de mochila y 3 rápidos; interfaz con I, cursor, iconos y traslado mediante clic en origen/destino. Una unidad por casilla, sin apilar.
- [x] Calcular el peso desde los mismos ejemplares, validar espacio/capacidad y mostrar la barra amarilla en el HUD. Pesos configurables en `ItemData` y `.tres`.
- [x] Aplicar penalización progresiva desde 24 kg y bloqueo de desplazamiento a 30 kg; permitir abrir inventario y soltar con Q para recuperar movilidad.
- [x] Recoger carne, piel, huesos y oro con E, mira, línea de visión y alcance de 2 m. Mantener el cuerpo si falla la inserción. Conservar recogida de armas por proximidad.
- [x] Soltar la casilla bajo el cursor usando escenas físicas originales, espacio de aparición comprobado e impulso moderado. Mantener cargador y recarga de cada arma.
- [x] Guardar las 23 casillas, incluidos huecos, armas y oro, en la mochila de muerte. Abrirla con E y recuperar por clic respetando peso y casillas; conservar dinero y reservas según su lógica previa.
- [x] Ejecutar pruebas de inventario, armas, combate, vida, botín y criaturas; verificar captura del ratón y Q con ventana. Revisar una captura de ambas cuadrículas.
- [ ] Completar una partida manual de recolección, carga, muerte y recuperación en el mapa real; revisar legibilidad y dispersión entre obstáculos.
- [x] Añadir consumible de curación y validar sus existencias y límites de vida. PiernaPollo se recoge con E, se equipa, se tira y se consume manteniendo clic izquierdo un segundo; cura 25 sin superar la vida máxima. Verificado en `tests/sprint3_recorrido.gd`.
- [ ] Incorporar comercio y catálogos de armas/munición y suministros/compra de botín, con validación de saldo, espacio y peso.
- [ ] Completar pueblo y casa reutilizando `Estructuras/Tienda/tienda.tscn` y los modelos disponibles.

**Entrega actual:** recoger recursos, administrar 23 casillas, equipar sin duplicar peso, llegar a la capacidad, soltar objetos, recuperar las pertenencias del cofre tras morir y consumir PiernaPollo para curarse. Resultados y archivos en `PROGRESO.md`. Quedan pendientes comercio, partida manual y guardado; el cofre conserva contenido durante la sesión. La navegación del mapa mantiene cuatro fallos previos entre jaulas y objetivos exteriores.

**Flujo de validación de inventario:** importar con Godot; ejecutar `tests/inventario.gd` sin ventana para lógica/físicas y con ventana para captura del ratón y Q bajo el cursor. Ejecutar las regresiones de `sprint1`, `vitales`, `combate`, `pistola`, `enemigos`, `criaturas`, `sprint2_cierre` y `criaturas_fisica` cuando cambien sus sistemas. Modificar el contenido mediante la API de `Inventario`; las vistas `items` y `barra_herramientas` son de lectura. Añadir un objeto mediante sus datos y escena, sin condicionales por nombre en el controlador.

### Sprint 4 · 29 de octubre–4 de noviembre — mapa y días

- Ampliar el escenario a un único mapa con pueblo seguro y tres zonas conectadas de dificultad creciente; revisar suelo, obstáculos y navegación.
- Crear puntos/zonas de aparición con límites de enemigos vivos y distancias mínimas respecto al jugador y al pueblo; evitar apariciones dentro de obstáculos.
- Mantener activos principalmente los enemigos cercanos y limitar cadáveres, proyectiles y objetos abandonados.
- Empezar en Día 1. Para esta beta, dormir en casa cierra el día: mostrar bajas, botín obtenido, dinero ganado/gastado y avanzar el contador. La iluminación día/noche es secundaria.
- Renovar encuentros al cambiar de día y ajustar recompensas para que comprar suministros permita nuevas salidas.

**Entrega verificable:** completar Día 1 y Día 2, con resumen correcto, pueblo seguro y encuentros renovados; recorrer el mapa sin quedar atrapado por colisiones o navegación.

### Sprint 5 · 5–11 de noviembre — menú y guardado

- Crear menú principal con nueva partida, cargar y salir; mostrar tres ranuras con día, fecha y estado vacío/ocupado. Añadir pausa con continuar, guardar y volver al menú.
- Guardar en `user://` usando IDs estables y versión del formato: día, dinero, vida/stamina, inventario, cantidades, estado de armas y referencias de la barra.
- Elegir un alcance manejable: guardar desde la casa/pueblo y restaurar allí. Regenerar enemigos y botín temporal del campo al cargar, explicándolo en la interfaz; no intentar serializar cada nodo del mundo para esta beta.
- Registrar el estado persistente necesario para evitar repetir el resumen diario o entregar recompensas dos veces. Incorporar escritura temporal con reemplazo y copia de respaldo; manejar archivos dañados sin cerrar el juego.
- Definir el esquema de datos desde el sprint 1, aunque la implementación completa ocurra aquí.

**Entrega verificable:** crear tres partidas independientes, cerrar el juego y recuperar cada una; conservar dinero, día e inventario sin duplicaciones, y manejar una ranura dañada con un mensaje claro.

### Sprint 6 · 12–18 de noviembre — estabilización y beta

- Congelar funciones nuevas y corregir fallos que impidan completar el ciclo de juego.
- Ajustar daño, stamina, peso, precios, botín y apariciones; incluir indicaciones breves de controles y objetivos.
- Revisar rendimiento en un equipo objetivo concreto; fijar un presupuesto de enemigos activos y simplificar mapa/efectos si es necesario.
- Preparar y probar una exportación para Windows fuera del editor; comprobar importaciones y permisos/licencias de los recursos incluidos.
- Probar una sesión de 30–45 minutos con varios días, muerte, sobrecarga, compras y cargas de partida; pedir a otra persona que complete el ciclo sin ayuda.

**Entrega verificable:** beta exportada que permite iniciar/cargar, cazar, comerciar, descansar y continuar durante al menos tres días sin fallos bloqueantes ni pérdida de progreso.

## Prioridades si falta tiempo

Reservar el final de cada sprint para probar su entrega y resolver errores. Mantener como imprescindibles combate, vida/stamina, inventarios, peso, comercio, días, menú y guardado. Reducir primero número de armas/especies, extensión decorada del mapa, animaciones especiales e iluminación avanzada; conservar al menos una variante de animal, monstruo y dinosaurio y un ataque a distancia para demostrar la arquitectura.

Las comprobaciones más valiosas son límites de peso, consumo de munición, transacciones sin saldo, botín único y guardado/carga sin duplicaciones. La beta se considera alcanzada cuando el ciclo completo resulta entendible y repetible, aunque todavía tenga gráficos provisionales y equilibrio pendiente.
