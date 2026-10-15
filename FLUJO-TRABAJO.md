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

La barra de tres espacios puede referenciar objetos de la mochila. Cada objeto debe tener una única ubicación lógica y contarse una sola vez en el peso, incluso equipado. Peso total = suma de peso unitario × cantidad. Propuesta inicial ajustable: hasta 80 % de capacidad, movimiento normal; entre 80 % y 100 %, penalización progresiva y carrera desactivada; por encima del 100 %, sin desplazamiento, pero permitiendo tirar, vender y gestionar objetos.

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
- [ ] Integrar un animal, un monstruo y un dinosaurio mediante escenas que reutilicen la base. Las cuatro criaturas cargan y tienen colisiones y distancias propias; falta resolver las rutas entre las jaulas del mapa y los objetivos exteriores.
- [x] Implementar ataques cuerpo a cuerpo y un ataque de proyectil enemigo. La araña usa un proyectil a distancia y conserva el golpe cercano.
- [x] Añadir la pistola mediante `ArmaFuego` y `ArmaFuegoData`: disparo inmediato, bala visual compartida, cargador de 8 por ejemplar y recarga automática o con R de 1.2 segundos. Las armas nuevas empiezan descargadas; las reservas limitadas están separadas por categoría y se rellenan con cuatro cajas del spawn. El cañón sigue la mira y el HUD muestra cargador y reserva solo con arma de fuego equipada. Los impactos conservan el aviso de daño; `tests/pistola.gd` pasa 49 comprobaciones.
- [x] Generar botín físico una sola vez al morir, eliminar cadáveres tras 10 segundos y conservar señales visuales básicas de daño y muerte. Las cantidades por criatura y la dispersión se verifican en `tests/sprint2_cierre.gd`.
- [x] Soltar armas, dinero perdido y mochila visual al morir el jugador. La mochila aún no permite recuperar contenido, conforme al alcance de este sprint.

**Entrega verificable:** pasan las pruebas sin ventana de botín, pistola, combate, vida y proyectil. `tests/criaturas_fisica.gd` conserva cuatro fallos de persecución a través de recintos; la integración de navegación del mapa y la revisión visual en partida siguen pendientes. El estado detallado se registra en `PROGRESO.md`.

### Sprint 3 · 22–28 de octubre — mochila y economía

- Incorporar mochila con cantidades, pilas, peso/capacidad y asignación a la barra de tres espacios.
- Aplicar las penalizaciones de carga y permitir soltar objetos aun estando inmóvil. Mostrar peso y causa de la penalización.
- Añadir consumible de curación, recursos y munición; impedir consumir sin existencia o curar por encima del máximo.
- Crear dinero y tiendas con catálogos: una de armas/munición y otra de suministros/compra de botín. Validar saldo, cantidades y capacidad de carga antes de confirmar transacciones.
- Reutilizar `Estructuras/Tienda/tienda.tscn` y los modelos disponibles para un pueblo mínimo y una casa.

**Entrega verificable:** combatir, recoger, sobrecargarse, liberar peso, vender botín y comprar suministros; equipar no duplica objetos ni reduce artificialmente el peso.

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
