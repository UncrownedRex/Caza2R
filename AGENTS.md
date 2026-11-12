# AGENTS.md — Caza2R

## Propósito y alcance

Este archivo reúne el contexto técnico del proyecto para futuros trabajos en este repositorio. Aplica a la carpeta raíz y sus subcarpetas. La sección final queda reservada para las reglas de código que añadirá personalmente el propietario.

Análisis inicial: 8 de octubre de 2026. Actualizado el 16 de octubre de 2026 tras integrar inventario, peso, recogida de recursos y recuperación de la mochila de muerte. La información describe la implementación observada; no constituye una especificación completa del juego. Se verificaron lógica y físicas sin ventana y controles de ratón con una ventana de Godot. La captura de la interfaz se revisó; queda una partida manual completa en el mapa.

## Resumen del proyecto

### Actualización: sprint 3 — inventario y mochila recuperable

- `Inventario` es la única implementación de almacenamiento. `_items` contiene 23 posiciones: 0–2 para la barra y 3–22 para la mochila. `items` y `player.barra_herramientas` devuelven vistas copiadas para lectura; modificar contenido mediante `agregar_item`, `quitar_item`, `mover_item` o `transferir_item`.
- Una unidad ocupa una casilla. Las armas usan primero la barra y después la mochila; los recursos solo usan las veinte posiciones de mochila. La inserción valida espacio compatible y capacidad antes de cambiar el contenido. No hay apilamiento.
- `ItemData.peso` es la propiedad común, configurable y sin valores negativos: carne 1, huesos 0.5, piel 0.5, oro 1, Bat 2, Katana 2.5 y Pistola 1 kg. Cada unidad recogida duplica sus datos; movimientos y transferencias conservan el ejemplar. Equipar solo crea su representación visual.
- `Inventario.peso_total` suma el contenido; `peso_cambiado` alimenta la barra amarilla del HUD. Capacidad predeterminada: 30 kg. El factor de movimiento es 1 hasta 24 kg y baja linealmente hasta 0 a 30 kg. Se conservan caminar/correr, gravedad, cámara, inventario y lanzamiento; no se puede iniciar salto ni gastar stamina corriendo inmóvil a carga máxima.
- La acción `ui_inventario` con I ya existía, pero no una escena de interfaz. Se añadió `Personajes/Player/ui_inventario.tscn` como `CanvasLayer/UIInventario`, integrado mediante `abrir_interfaz`/`cerrar_interfaz`. Clic en origen y destino mueve o intercambia objetos; Q sobre una casilla propia ocupada suelta una unidad. I, Escape y el botón cierran.
- `InteraccionRecursos.gd` consulta un rayo desde la cámara de hasta 2 m, que respeta el primer cuerpo y las paredes. E recoge el recurso apuntado o abre una mochila de muerte; consume ese intento antes de la recogida por proximidad de armas/cajas. No elimina el cuerpo hasta aceptar la inserción.
- `RecursoMundo` conserva las escenas físicas originales y obtiene sus datos de `CatalogoRecursos.datos()` y los cuatro `item_*.tres`. `GeneradorObjetos` asigna los datos al soltar y limita el impulso del recurso; el frenado y la fricción mantienen una dispersión moderada. La prueba en suelo plano verifica aproximadamente 4 m; pendientes y golpes externos pueden desplazarlo más.
- Por la ampliación solicitada durante el sprint, al morir **todas las pertenencias de las 23 casillas, incluidas armas, oro y huecos**, pasan a `MochilaMuerte/Inventario` conservando sus posiciones. Las armas ya no aparecen sueltas por muerte. La pérdida de dinero conserva su objeto físico y cálculo previo. Las reservas siguen en el jugador y no ocupan casillas ni pesan.
- E sobre la mochila abre dos cuadrículas; clic en una pertenencia del cofre la recupera si cabe por espacio y peso. Se intenta su posición original y luego otra compatible. El cofre mantiene el resto, permanece aunque se vacíe y cierra su interfaz si deja de estar al alcance o desaparece. La muerte en el vacío usa el último suelo pisado.
- La recarga y el cargador se conservan al guardar, equipar, tirar, morir y recuperar. Las capacidades de reservas 10/120/30/40 y las armas existentes no se ampliaron. Comercio, consumibles, pilas y guardado siguen pendientes; el contenido del cofre persiste durante la sesión, sin guardado en disco todavía.
- Evidencia y resultados actuales: `tests/inventario.gd`, `PROGRESO.md` y `FLUJO-TRABAJO.md`. Continúan los cuatro fallos conocidos de navegación entre jaulas de `tests/criaturas_fisica.gd`.

### Actualización: sprint 2 — criaturas

- Las criaturas reutilizan `Enemigo.gd` para vida, percepción, navegación, deambulación, persecución, regreso al origen, combate y barra 3D. La araña sigue siendo el enemigo base; se incorporaron el venado pasivo, el Triceratops neutral y el Rex carnívoro.
- `Personajes/SistemaRuido.gd` es un autoload de señal. El jugador emite un pulso de ruido cada 0.3 segundos mientras se mueve: radio 8 al caminar y 16 al correr.
- `Animales/AnimalPasivo.gd` añade grupos `CriaturaPasiva` y `Presa`, huida ante ruido o daño, movimiento aleatorio y pausas aleatorias para comer. `Animales/Venado/venado.gd` configura las animaciones `AnimalArmature|Idle`, `Walk`, `Gallop`, `Eating` y `Death`.
- El Triceratops pertenece a `DinosaurioNeutral`: solo se vuelve hostil al recibir daño, alerta a los neutrales cercanos y deja de perseguir al perder o alejarse del objetivo. Usa `Armature|Triceratops_` con Idle, Walk, Run, Attack y Death.
- El Rex pertenece a `DinosaurioCarnivoro`: es hostil al jugador y busca también objetivos vivos del grupo `Presa`, de modo que caza venados y Triceratops. Usa `Armature|TRex_` con Idle, Walk, Run, Attack y Death.
- Cada escena ajusta sus colisiones, `NavigationAgent3D`, área de detección, alcance y altura de barra a su tamaño. Colores de barra: enemigos rojo, animales verde, herbívoros azul y carnívoros amarillo.
- La navegación del mapa cubre el suelo de 1000 × 1000 unidades, incluidos los puntos de aparición del venado y el Rex. Los tres personajes tienen una colisión fina a la altura de sus patas que mantiene su raíz cerca de `y = 0` al caminar.
- La base `Enemigo` elige una sola animación de movimiento por fotograma; los dinosaurios usan Walk para deambular y Run para perseguir. Idle, Walk y Run del Triceratops se repiten. El Rex selecciona el objetivo vivo más cercano que puede detectar y alcanzar, descartando presas muertas.

### Actualización: sprint 2 — pistola

- `ArmaFuego.gd` extiende `ItemMundo` y reutiliza interacción, equipamiento, entrada de ataque y lanzamiento. El disparo consulta el espacio físico desde `Camera3D`, excluye al jugador y al arma, y daña al primer cuerpo compatible. Instancia `Objetos/Bala.tscn` desde `BocaCanon` hasta el punto de impacto como efecto visual; la bala no aplica daño ni colisiona. El cañón sigue la dirección de la cámara mientras `punto_empunadura` permanece sobre la mano.
- `ArmaFuegoData.gd` extiende `ItemData`; configura daño, alcance, capacidad, categoría, espera entre disparos, tiempo de recarga, animación y máscara. Cada pistola nueva empieza con cargador vacío. La recarga automática al agotar el cargador y la manual con R usan la reserva de pistola del jugador; solo empiezan si queda munición. El cargador sigue siendo de 8 balas y la recarga de 1.2 segundos.
- `Inventario.agregar_item()` duplica los datos de cada unidad; cada arma de fuego del suelo también duplica sus datos al iniciar. Cambiar de espacio, guardar en mochila o tirar y recoger la pistola conserva balas y tiempos pendientes. La recarga continúa mientras el arma está guardada.
- La pistola inicial está en `Mapa/main.tscn` cerca del bate y la katana. La escena conserva el modelo y las colisiones creadas por el propietario; se añadieron el script, el `Area3D` de recogida y `BocaCanon`. El inventario usa `Pistola_Icono.png`, añadido por el propietario. La escala equipada es `0.01`; `punto_empunadura` fija el mango en `Middle1.R` mientras el cañón sigue la mira, incluso al inclinar la cámara.
- `HUD/PanelMunicion` muestra cargador, reserva y el estado «Recargando» solo mientras hay un arma de fuego equipada. Desaparece al cambiar a un arma blanca, un espacio vacío o al soltar la pistola. `HUD/Mira` es una cruz pequeña centrada que deja pasar el ratón. Las armas blancas y de fuego reutilizan `ItemMundo.mostrar_numero_danio()` para mostrar el daño confirmado junto a la mira.
- El jugador usa `Idle_Gun_Pointing` con la pistola quieta y `Idle_Gun_Shoot` al disparar; con bate o katana quietos usa `Idle_Sword`. Sin arma usa `Idle` original. Los dos nuevos reposos se repiten desde `AnimationTree`, sin cambiar los recursos importados; Walk, Run, Sword_Slash y Death conservan su comportamiento.

### Actualización: sprint 2 — botín, munición y muerte

- `Objetos/Recursos/` conserva las escenas físicas originales de carne, hueso, piel, oro y dinero. Desde el sprint 3, los cuatro recursos se recogen mediante la mira y E. El dinero físico conserva su valor; su recogida sigue pendiente. `CatalogoRecursos` relaciona tipos, escenas y datos de inventario.
- `TablaBotin` y `BotinOpcion` configuran cantidad total y pesos por tipo. `Enemigo._morir()` genera el botín una sola vez: araña 1 oro; venado 2, Triceratops 6 y Rex 12 unidades animales. Cada unidad es un cuerpo físico independiente. `GeneradorObjetos` crea cuerpos y aplica dispersión, también para armas y dinero del jugador.
- Los cadáveres mantienen su animación de muerte y se eliminan tras 10 segundos; los recursos se agregan a la escena principal y permanecen. El punto de origen de la criatura se ajusta a la altura del suelo al apoyarse por primera vez.
- `MunicionJugador` almacena cuatro reservas independientes, inicialmente vacías: tirador 10, asalto 120, escopeta 30 y pistola 40. Las cuatro escenas de `Objetos/Municion/` son cajas reutilizables con E en el spawn: rellenan solo la reserva correspondiente y nunca se consumen. La recarga aparta los cartuchos al iniciarse y los añade al cargador al terminar; ese estado queda en el ejemplar del arma aunque se guarde o se tire.
- Desde el sprint 3, al morir se transfiere el inventario completo a la mochila recuperable y se crea una instancia física de dinero con el importe perdido. Esto reemplaza el lanzamiento individual de armas y el diccionario vacío provisional del sprint 2. Al caer al vacío, se usa el último suelo pisado. La reserva de munición permanece en el jugador.
- La araña conserva el golpe cercano e incorpora una esfera visual de proyectil para objetivos entre su alcance cuerpo a cuerpo y `alcance_proyectil`; el proyectil comprueba colisiones mediante un rayo en cada paso de física. Las barras, números de daño, animaciones de muerte y mensajes siguen proporcionando señales visuales básicas.
- Validación del cierre original del sprint 2: 66 comprobaciones de botín, cadáver, cajas, munición, proyectil y muerte; 49 de pistola. El sprint 3 adapta las expectativas de muerte; consultar `PROGRESO.md` para las cifras actuales. La malla de navegación plana sigue sin representar las paredes y puertas de las jaulas.

- Nombre configurado: **Caza2R**.
- Juego 3D en etapa de prototipo, con cámara, movimiento, salto, animaciones, tres espacios rápidos y veinte de mochila.
- Motor: Godot. `project.godot` declara las características `4.7` y `Forward Plus`; esto describe la configuración guardada, sin confirmar la versión instalada.
- Lenguaje implementado: GDScript, con componentes reutilizables para objetos y estadísticas vitales.
- Física: `Jolt Physics`.
- Controlador de renderizado configurado para Windows: `d3d12`.
- Escena principal configurada: `res://Mapa/main.tscn`; la escena conserva el UID `uid://l3wkc3qab7n2`.
- Existe una sección `[dotnet]` con `project/assembly_name="Caza2R"`, pero no se encontraron scripts C#, soluciones ni proyectos .NET.
- `SistemaRuido` es el único autoload declarado; no hay complementos en una carpeta `addons`.

Ya existe botín físico, recogida de recursos, almacenamiento por casillas/peso y recuperación de pertenencias tras morir. Faltan comercio y el ciclo de caza completo.

## Organización de archivos

| Ruta | Contenido y función |
| --- | --- |
| `project.godot` | Configuración del motor, escena inicial, entradas, física y renderizado. |
| `Mapa/main.tscn` | Escenario principal y composición de instancias. |
| `Personajes/Player/player.tscn` | Jugador, modelo animado, cámara, colisión, árbol de animación y HUD. |
| `Personajes/Player/player.gd` | Movimiento, cámara, inventario, equipamiento, lanzamiento y actualización del HUD. |
| `Personajes/EstadisticasVitales.gd` | Componente reutilizable de vida, stamina, daño, curación y regeneración. |
| `Personajes/Inventario.gd` | Componente único de 23 casillas, validación, peso, movimientos y transferencias. |
| `Personajes/Player/ui_inventario.gd`, `.tscn` | Cuadrículas del jugador y cofre, selección, traslado y Q bajo el cursor. |
| `Personajes/Player/InteraccionRecursos.gd` | Mira, rango, línea de visión y mensajes para recursos y mochila de muerte. |
| `Personajes/Player/hud_jugador.gd` | Barras, valores de estadísticas, dinero y mensajes del jugador, actualizados por señales. |
| `Objetos/ItemData.gd` | Clase de recurso con los datos de un objeto. |
| `Objetos/ItemMundo.gd` | Clase de objeto físico que permite recogerlo y ejecutar una acción. |
| `Objetos/ArmaBlancaData.gd` | Datos reutilizables de daño, alcance, espera y animación de armas blancas; extiende `ItemData`. |
| `Objetos/ArmaBlanca.gd` | Objeto cuerpo a cuerpo con recogida/equipamiento y aplicación de daño; extiende `ItemMundo`. |
| `Objetos/ArmaFuegoData.gd` | Datos reutilizables de daño, cargador, munición, alcance y espera de disparo. |
| `Objetos/ArmaFuego.gd` | Conducta reutilizable de disparo inmediato desde la cámara; extiende `ItemMundo`. |
| `Personajes/MunicionJugador.gd` | Reservas de munición por categoría y límites configurables. |
| `Objetos/GeneradorObjetos.gd`, `TablaBotin.gd`, `BotinOpcion.gd` | Aparición física compartida y selección ponderada de botín. |
| `Objetos/Recursos/`, `Objetos/Municion/`, `Objetos/Mochila/` | Recursos recogibles, sus datos e iconos, cajas ilimitadas y mochila recuperable de 23 casillas. |
| `Enemigos/ProyectilEnemigo.gd`, `.tscn` | Proyectil visual y dañino de la araña. |
| `Objetos/Bala.tscn`, `Objetos/Bala.gd` | Bala luminosa compartida como trayectoria visual temporal de armas de fuego. |
| `Objetos/Bat/bat.tscn` | Bate físico con modelo, colisión y área de recogida. |
| `Objetos/Bat/item_bat.tres` | Datos del bate: nombre, icono y escena del mundo. |
| `Objetos/Katana/katana.tscn` | Katana física con el comportamiento reutilizable de armas blancas. |
| `Objetos/Katana/item_katana.tres` | Datos de la katana: daño 50, stamina 15 e icono propio. |
| `Objetos/Pistola/Pistola.tscn`, `item_pistola.tres`, `Pistola_Icono.png` | Escena física, datos e icono de la pistola. |
| `Estructuras/Tienda/tienda.tscn` | Modelo de tienda con cuerpo estático y colisiones. |
| `Objetos/Bat/Bat_Icono.png` | Icono del bate para el inventario. |
| `tests/sprint1.gd` | Comprobaciones de equipamiento, iconos, acciones de entrada y bloqueo de interfaces. |
| `tests/vitales.gd` | Comprobaciones de regeneración, consumo, agotamiento, muerte, penalización y vacío. |
| `tests/combate.gd` | Receptores temporales para comprobar daño, alcance, obstáculos y animaciones de golpe/muerte. |
| `tests/pistola.gd` | Comprueba recogida, empuñadura, disparo, bala visual, recarga, HUD, lanzamiento y reposos por arma. |
| `tests/enemigos.gd` | Comprobaciones de la araña, navegación, daño y barra de vida. |
| `tests/criaturas.gd` | Comprobaciones de carga, animaciones, barras, ruido, huida y agresión de venado, Triceratops y Rex. |
| `tests/criaturas_fisica.gd` | Simulación real de apoyo en suelo, navegación, animaciones continuas, ruido del jugador, huida, defensa y caza entre especies. |
| `tests/sprint2_cierre.gd` | Verifica botín, persistencia de objetos, cajas, reservas, proyectiles y muerte del jugador. |
| `tests/inventario.gd` | Inventario, peso, límites, físicas, recogida por mira, HUD, recarga guardada y recuperación del cofre. Admite ejecución con y sin ventana. |
| `Assets/` | Modelos 3D y texturas, organizados por categoría. |
| `icon.svg` | Icono de la aplicación. |
| `*.gd.uid` | Identificadores de los scripts gestionados por Godot. |
| `*.import` | Configuración de importación de modelos e imágenes. |
| `.godot/` | Caché local y archivos generados por Godot; ignorados por Git. |
| `Personajes/Player/Temporales/player.tscn700548706.tmp`, `Personajes/Player/Temporales/player.tscn726921622.tmp` | Archivos temporales existentes, también versionados; no son la escena del jugador activa. |

## Escenas y relaciones

### `Mapa/main.tscn`

La raíz es un `StaticBody3D`. Incluye un suelo verde de 1000 × 1000 unidades mediante `PlaneMesh`, una colisión `BoxShape3D`, una región de navegación del mismo tamaño y una luz direccional.

Instancia los siguientes elementos:

- `Player`: `Personajes/Player/player.tscn`.
- `Pinos`: `Assets/Naturaleza/Pinos.glb`.
- `Arboles y rocas`: `Assets/Naturaleza/Arboles y rocas.glb`.
- `Root Scene`: `Assets/Estructuras/Casa.glb`.
- `Bat`: `Objetos/Bat/bat.tscn`, con `datos_item` asignado a `Objetos/Bat/item_bat.tres` desde esta escena.
- `Katana`: `Objetos/Katana/katana.tscn`, con `datos_item` asignado a `Objetos/Katana/item_katana.tres` desde esta escena.
- `Pistola`: `Objetos/Pistola/Pistola.tscn`, con `datos_item` asignado a `Objetos/Pistola/item_pistola.tres` desde esta escena.
- `Arana`: instancia hostil reutilizable de `Enemigos/Arana/Arana.tscn`.
- `Venado`, `Triceratops` y `Rex`: instancias de las escenas de criatura del sprint 2; sustituyen al antiguo modelo decorativo `Willy`.
- `Tienda`: `Estructuras/Tienda/tienda.tscn`.

La escena principal no tiene script propio. La IA del Rex está en `Dinosaurios/Carnivoros/Rex/rex.gd` y reutiliza `Enemigos/Enemigo.gd`.

### `Personajes/Player/player.tscn`

- Raíz `Player`, de tipo `CharacterBody3D`, con `Personajes/Player/player.gd`.
- Modelo `Personaje`, instancia de `Assets/Personaje/PersonajeMasculino.glb`.
- Colisión de cápsula: radio 0.3, altura 1.7.
- `Camera3D` sigue el hueso `Head` mediante `CameraCabeza`; el soporte suaviza al 25 % los movimientos de animación y el pivote limita la inclinación vertical a ±80 grados.
- `AnimationTree` con máquina de estados y enlace al `AnimationPlayer` del modelo.
- `BoneAttachment3D` dentro del esqueleto, unido al hueso `Middle1.R`, índice 39.
- HUD en `CanvasLayer/HUD/HBoxContainer`, anclado abajo al centro, con `Slot1`, `Slot2` y `Slot3`; cada espacio es un `Panel` de tamaño mínimo 64 × 64 con un `TextureRect` para su icono. `HUD/PanelMunicion` está abajo a la derecha y solo aparece con un arma de fuego equipada. `HUD/Mira` ocupa 16 × 16 píxeles en el centro. El HUD deja pasar los eventos del ratón.
- `CanvasLayer/MenuJuego`: panel básico abierto con Escape, con botón para volver al juego.
- `EstadisticasVitales`: componente de vida/stamina; `HUD/Estadisticas` contiene sus barras y el saldo. `HUD/Mensajes` lista hasta diez avisos temporales o persistentes desde la parte superior de la pantalla.

Rutas que el script utiliza directamente:

```text
Camera3D
AnimationTree
CanvasLayer/HUD/HBoxContainer/Slot1
CanvasLayer/HUD/HBoxContainer/Slot2
CanvasLayer/HUD/HBoxContainer/Slot3
Personaje/RootNode/CharacterArmature/Skeleton3D/BoneAttachment3D
```

Cambiar la jerarquía afecta a estas referencias. Los estados de locomoción se llaman exactamente `CharacterArmature|Idle`, `CharacterArmature|Walk` y `CharacterArmature|Run`; sus transiciones usan fundidos de 0.2 segundos. El reposo alterna entre Idle, `Idle_Sword` e `Idle_Gun_Pointing` según el arma. `CharacterArmature|Sword_Slash`, `CharacterArmature|Idle_Gun_Shoot` y `CharacterArmature|Death` son estados de acción que el controlador inicia directamente. `AnimationTree` se procesa en física para acompañar el instante de impacto.

### `Objetos/Bat/bat.tscn` y `Estructuras/Tienda/tienda.tscn`

El bate tiene raíz `RigidBody3D`, script `Objetos/ArmaBlanca.gd` (derivado de `ItemMundo`), un modelo importado, una colisión cilíndrica de altura 0.99 y radio 0.04, y un `Area3D` con esfera de radio 1 para detectar al jugador.

La tienda tiene raíz `StaticBody3D`, un modelo importado y cinco formas de colisión: una para la tienda y cuatro para postes. No tiene lógica de comercio implementada.

## Scripts y comportamiento

### `Personajes/Player/player.gd`

- Parámetros exportados: `walk_speed = 4.0`, `run_speed = 7.0`, `jump_velocity = 4.5` y `mouse_sensitivity = 0.003`.
- Lee la gravedad desde `physics/3d/default_gravity`.
- En `_ready()`, añade al jugador al grupo `Jugador`, captura el ratón y actualiza el HUD.
- El ratón gira el cuerpo horizontalmente y la cámara verticalmente; el ángulo vertical está limitado a ±80 grados.
- Procesa movimiento relativo a la orientación del cuerpo y aplica `move_and_slide()`.
- Selecciona Idle según el arma equipada, o Walk/Run según movimiento y carrera. No implementa un estado específico de salto.
- `Inventario` conserva los 23 espacios y la selección de la barra rápida. `player.barra_herramientas` ofrece una vista de lectura de los tres primeros; `slot_activo` delega en el componente.
- `agregar_item()` valida capacidad y tipo de casilla, muestra el motivo de rechazo y devuelve éxito o fracaso. `contenido_cambiado` actualiza la mano solo si cambió el ejemplar activo.
- `cambiar_slot_activo()` actualiza el HUD y el objeto visible en la mano.
- `equipar_item_actual()` instancia `escena_mundo`, congela los cuerpos rígidos, desactiva sus colisiones directas y la detección de sus áreas directas, y añade la instancia a la mano.
- La transformación al equipar procede de `ItemData`: posición, rotación en grados y escala. El recurso del bate conserva posición `(-0.005, 0.001, -0.0001)`, rotación Z de 90 grados y escala `(0.01, 0.01, 0.01)`.
- Antes de añadir a la mano un `ItemMundo`, le asigna `datos_item` y activa `esta_equipado`. El objeto tirado es una instancia nueva con física y bandera desactivada.
- `abrir_interfaz(control)` y `cerrar_interfaz()` gestionan un `Control` activo y el ratón. Mientras hay interfaz, bloquean movimiento, carrera, salto, cámara, ataque, selección, recogida y lanzamiento. La gravedad y el mundo siguen activos; no es una pausa global.
- Ocultar o eliminar la interfaz activa restaura los controles. Las futuras tiendas e inventarios deben abrir sus paneles mediante esta API del jugador.
- `tirar_objeto_activo()` delega en `tirar_objeto(indice)`. Busca espacio cercano con rayo y volumen físico para no crear el cuerpo dentro del jugador o de una pared, conserva los datos y aplica un impulso pequeño. Solo retira el objeto del inventario si se generó correctamente.
- `usar_item_equipado()` invoca `ejecutar_accion()` si el objeto tiene ese método.
- `actualizar_ui()` resalta el espacio seleccionado y colorea los espacios ocupados de verde y los vacíos de gris; intenta mostrar el icono mediante un hijo llamado `TextureRect`.
- `mostrar_mensaje()` muestra avisos en la lista superior. Los objetos cercanos añaden un aviso persistente de recogida y lo retiran al alejarse, recogerse o eliminarse; stamina, muerte y reaparición son avisos temporales.

### Vida, stamina y reaparición

`Personajes/EstadisticasVitales.gd` extiende `Node`. Emite `vida_cambiada`, `stamina_cambiada` y `murio`. El controlador llama a `actualizar(delta)` en cada paso de física; los cambios llegan al HUD mediante señales.

- Vida y stamina máximas: 100. Vida: regenera 2 por segundo tras 5 segundos sin daño. Stamina: regenera 20 por segundo tras 1 segundo sin consumir; no se regenera durante la carrera.
- Correr con dirección de movimiento consume 18 de stamina por segundo. Agotarse obliga a caminar hasta recuperar 25; mantener Shift quieto no consume stamina.
- El costo por uso está en `ItemData.costo_stamina`, por defecto cero. El bate cuesta 15. Sin stamina suficiente, el objeto no ejecuta su acción; usar la mano vacía o interactuar con una interfaz no consume stamina.
- `player.recibir_danio(cantidad)` es la entrada de daño para futuros enemigos. El componente también ofrece `curar(cantidad)` y `restaurar()`. La curación/regeneración normal no revive ni supera los máximos.
- Dinero provisional inicial: 100. Al morir pierde el 20 % del saldo, redondeado hacia arriba y sin quedar negativo. El valor se muestra en el HUD; todavía no hay comercio ni guardado.
- Muerte: cierra interfaces, cancela el golpe, bloquea controles, detiene el cuerpo e inicia `CharacterArmature|Death` (1.042 segundos, sin bucle). Reaparece después del mayor valor entre la demora configurada (1.5 segundos por defecto) y la duración de Death. La penalización se aplica una sola vez aunque reciba más daño mientras está muerto.
- Por ahora la casa es la posición y orientación globales guardadas al iniciar el personaje. Reaparecer restaura ambas, la cámara, la vida y la stamina; deja las pertenencias en la mochila recuperable y el dinero perdido en el mundo, y elimina la velocidad de caída.
- Caer más de 25 unidades por debajo de la altura inicial usa el mismo proceso de muerte, incluso con una interfaz abierta.
- Máximos y regeneración se ajustan en `EstadisticasVitales`; consumo de carrera, umbral de recuperación, dinero inicial, porcentaje de pérdida, demora y profundidad del vacío se ajustan en `Player`.

### `Objetos/ItemData.gd`

Declara `class_name ItemData`, que extiende `Resource`. Expone:

| Propiedad | Tipo | Función |
| --- | --- | --- |
| `nombre` | `String` | Nombre visible; por defecto `Objeto`. |
| `id_item` | `StringName` | Identificador estable para futuras partidas guardadas. |
| `descripcion` | `String` | Texto descriptivo del objeto. |
| `categoria` | `ItemData.Categoria` | General, arma, consumible, recurso o munición. |
| `peso` | `float` | Peso unitario en kg; rechaza negativos/no finitos y emite `changed` para actualizar inventario/HUD. |
| `precio` | `int` | Valor base preparado para comercio. |
| `maximo_pila` | `int` | Preparación para pilas futuras; en este sprint cada unidad ocupa una casilla. |
| `icono` | `Texture2D` | Imagen del inventario. |
| `escena_mundo` | `PackedScene` | Escena que se instancia para equipar o tirar el objeto. |
| `costo_stamina` | `float` | Costo de ejecutar la acción del objeto; por defecto cero. |
| `posicion_mano` | `Vector3` | Desplazamiento local al equipar; por defecto cero. |
| `rotacion_mano_grados` | `Vector3` | Giro local en grados al equipar; por defecto cero. |
| `escala_mano` | `Vector3` | Escala local al equipar; por defecto uno. |

### `Objetos/ItemMundo.gd`

Declara `class_name ItemMundo`, que extiende `RigidBody3D`.

- Exporta `datos_item: ItemData`.
- Conecta las señales `body_entered` y `body_exited` del hijo `Area3D`.
- Detecta cuerpos del grupo `Jugador` y guarda `jugador_en_rango`.
- Al recibir `ui_accionar`, intenta llamar a `agregar_item(datos_item)` en el jugador; si funciona, elimina la instancia del mundo.
- Tiene la bandera `esta_equipado`, inicialmente falsa, para omitir detección e interacción cuando esté en la mano.
- `portador` referencia al jugador cuando el objeto está equipado. Las categorías sobrescriben `ejecutar_accion()`; la base solo informa que el objeto no tiene acción de uso.

### Armas blancas y golpe del bate

- `ArmaBlancaData` extiende `ItemData` y permite configurar daño, alcance, ancho/alto del golpe, fracción de impacto, espera entre golpes, animación y máscara de objetivos.
- `Objetos/Bat/item_bat.tres` usa esta clase con daño 20; `Objetos/Katana/item_katana.tres` reutiliza la misma clase con daño 50. Ambas usan stamina 15, alcance 2, ancho 1.2, alto 1.6 y espera mínima de 1 segundo.
- La animación predeterminada de todas las armas blancas es `CharacterArmature|Sword_Slash`: dura 1 segundo y no se repite. El bate aplica su impacto al 35 % de la duración (0.35 segundos).
- `ArmaBlanca.puede_ejecutar_accion()` comprueba que está equipada, tiene portador y puede iniciar el golpe. El jugador valida esto antes de descontar stamina, evitando gasto extra por clics durante la espera.
- El jugador reproduce la animación; la locomoción no la interrumpe. Al terminar vuelve a Idle/Walk/Run según el movimiento. La espera efectiva entre golpes nunca es menor que la animación.
- El impacto consulta un volumen delante del jugador. Cada cuerpo recibe daño una sola vez por golpe; se excluyen jugador/arma y se comprueba que no haya un obstáculo delante del objetivo.
- Los futuros enemigos deben ser cuerpos físicos en una capa incluida en `mascara_objetivos` (por defecto 1) y exponer `recibir_danio(cantidad)`. No se requiere un enemigo concreto ni se añade IA en esta implementación.
- Cambiar de objeto, tirarlo, abrir una interfaz o morir cancela el impacto pendiente; cambiar de espacio no elimina la espera entre golpes. La reaparición restaura Idle y permite atacar de nuevo.
- Para espadas, machetes u otras armas blancas, crear su propia carpeta y recurso `ArmaBlancaData`, reutilizando `ArmaBlanca.gd` y la animación predeterminada; añadir un script derivado solo si la conducta lo necesita.

### Flujo de los objetos

```text
Objetos/Bat/item_bat.tres (ItemData)
  → Bat en Mapa/main.tscn (ItemMundo con datos_item)
  → detección por Area3D + E
  → barra_herramientas del jugador
  → instancia de escena_mundo en BoneAttachment3D
  → clic izquierdo: ejecutar_accion()
  → Q: nueva instancia física en el mundo
```

## Controles actuales

| Entrada | Acción | Comportamiento |
| --- | --- | --- |
| W / A / S / D y flechas | `ui_up`, `ui_left`, `ui_down`, `ui_right` | Movimiento. También hay entradas de cruceta y ejes de mando. |
| Shift | `ui_correr` | Correr mientras se mantiene pulsado. |
| Acción predeterminada de aceptación | `ui_accept` | Saltar cuando está en el suelo; no redefinida en `project.godot`. |
| Movimiento del ratón | `InputEventMouseMotion` | Girar cuerpo y cámara con el ratón capturado. |
| Acción predeterminada de cancelar (Escape) | `ui_cancel` | Abrir el panel de juego o cerrar la interfaz activa; no redefinida en `project.godot`. |
| E | `ui_accionar` | Recoger armas cercanas; recoger un recurso o abrir una mochila apuntados a un máximo de 2 m. |
| I | `ui_inventario` | Abrir/cerrar el inventario. Clic en origen y destino mueve objetos; clic en el cofre recupera una pertenencia. |
| Q | `ui_tirar` | Tirar el objeto activo durante el juego o el de la casilla propia bajo el cursor con inventario abierto. |
| R | `ui_recargar` | Recargar el arma de fuego equipada si el cargador no está lleno. |
| 1 / 2 / 3 | `ui_slot1`, `ui_slot2`, `ui_slot3` | Selección de espacios mediante acciones remapeables. |
| Clic izquierdo | `ui_atacar` | Ejecutar la acción del objeto equipado. |

La selección utiliza el mapa de entradas. El salto se solicita mediante entrada no consumida por el GUI, para evitar que aceptar un botón provoque un salto al cerrar la interfaz.

## Recursos gráficos disponibles

Los modelos son principalmente `.glb`; `Arco.fbx` es la excepción. Las texturas son `.png` y `.jpg`, acompañadas de sus archivos `.import`.

- `Assets/Animales`: Alpaca, Apatosaurus, Burro, Caballo1, Caballo2, Hachi, Lobo, Luna, Parasaurolophus, Puerco, Rata, Reno, Stegosaurus, T-Rex, Toro, Triceratops, Vaca, Velociraptor, Venado y Zorro.
- `Assets/Armas`: Arco, Bat, Flecha, HotDogTactico, Pistola y Rifle.
- `Assets/Enemigos`: EnemigoArana, EnemigoDemonio, EnemigoHongo y EnemigoPez.
- `Assets/Estructuras`: Casa, Pozo y Tienda.
- `Assets/Naturaleza`: Arbol, Arboles y rocas, CaminoRoca, Pasto, Pino, Pinos, Planta1–3, Roca1–3 y Tocon, además de texturas.
- `Assets/Objetos`: Carne, Dingus, Hueso, Piel y Sombrero, además de texturas.
- `Assets/Personaje`: Granjero, PersonajeFemenino y PersonajeMasculino.

La disponibilidad de un modelo no implica que tenga comportamiento de juego. No se encontraron documentos de licencias o atribuciones; los nombres de algunas texturas no bastan para determinar sus condiciones de uso.

## Configuración y convenciones observadas

Esta sección describe lo existente; las reglas personales se definirán más adelante.

- `.editorconfig` configura UTF-8.
- `.gitattributes` configura normalización de texto a finales de línea LF.
- `.gitignore` excluye `.godot/` y `/android/`.
- Los scripts usan tabulaciones, nombres de funciones y variables en `snake_case`, anotaciones `@export` y `@onready`, y tipado explícito en buena parte del código.
- Hay nombres y comentarios en español e inglés; los nombres de grupos y nodos distinguen mayúsculas y minúsculas.
- Las referencias de escenas y recursos combinan rutas `res://` con identificadores UID.

## Ejecución y validación

Para abrir el proyecto, importar `project.godot` desde el gestor de proyectos de Godot y ejecutar la escena principal con F6 sobre `Mapa/main.tscn`, o el proyecto con F5.

No se encontraron configuración de integración continua, `export_presets.cfg`, README ni manifiestos de dependencias externos. `godot` y `godot4` no están en el PATH de la sesión, pero se encontró y utilizó Godot 4.7.2 en la ubicación registrada por el editor.

Prueba automatizada del sprint 1, usando la ruta de tu ejecutable de Godot:

```powershell
& 'RUTA/AL/Godot_console.exe' --headless --path . --script res://tests/sprint1.gd --log-file .godot/sprint1-tests.log
```

La prueba carga la escena inicial definida en `project.godot`, verifica que sea `Mapa/main.tscn` y comprueba que no existan copias de main, player, bat o tienda en la raíz. También comprueba equipamiento, transformación por objeto, iconos, entradas remapeadas, bloqueo/restauración de controles y recogida/lanzamiento. No modifica el mapa de entradas guardado en disco.

Prueba de estadísticas vitales:

```powershell
& 'RUTA/AL/Godot_console.exe' --headless --path . --script res://tests/vitales.gd --log-file .godot/vitales-tests.log
```

Comprueba barras y límites, esperas de regeneración, consumo de carrera/ataques, agotamiento, penalización única, restauración de controles, inventario conservado y muerte por vacío desde un origen global distinto de cero.

Prueba de combate y animaciones:

```powershell
& 'RUTA/AL/Godot_console.exe' --headless --path . --script res://tests/combate.gd --log-file .godot/combate-tests.log
```

Usa cuerpos de prueba que solo existen durante la prueba, sin añadir enemigos al mapa. Comprueba daño de 20, impacto único, alcance, paredes, espera, consumo, cambios reales en la pose de la mano y reproducción/restauración de Sword_Slash y Death.

Prueba de pistola y reposos por arma:

```powershell
& 'RUTA/AL/Godot_console.exe' --headless --path . --script res://tests/pistola.gd --log-file .godot/pistola-tests.log
```

Comprueba recogida mediante `Area3D`, empuñadura y cañón al inclinar la cámara, mira centrada, números de daño, HUD, bala visual, disparo inmediato, pared, espera, consumo y agotamiento de munición, recarga automática y manual, bloqueo durante la recarga, conservación de estado al cambiar de espacio y al soltarla, e Idle según el arma.

Pruebas de criaturas del sprint 2:

```powershell
& 'RUTA/AL/Godot_console.exe' --headless --path . --script res://tests/enemigos.gd
& 'RUTA/AL/Godot_console.exe' --headless --path . --script res://tests/criaturas.gd
& 'RUTA/AL/Godot_console.exe' --headless --path . --script res://tests/criaturas_fisica.gd
& 'RUTA/AL/Godot_console.exe' --headless --path . --quit-after 600
```

En la validación del 13 de octubre de 2026 se usó `C:/Program Files/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe`: 48 comprobaciones del sprint 1, 43 de vitales, 38 de combate, 23 de enemigos, 42 de criaturas y 27 de física de criaturas sin fallos. La prueba física se repitió para comprobar la deambulación aleatoria; el mapa arrancó durante 600 fotogramas sin errores.

En la validación del 14 de octubre de 2026, `tests/pistola.gd` pasó 45 comprobaciones de disparo, HUD, recarga, bala visual, mira, número de daño y orientación hacia la cámara; `tests/combate.gd` 38 y `tests/sprint1.gd` 48 sin fallos tras estos cambios. En la validación anterior, `tests/vitales.gd` pasó 43, `tests/enemigos.gd` 23 y `tests/criaturas.gd` 42; el editor cargó las escenas y el mapa arrancó 600 fotogramas sin errores en modo sin ventana. Se capturó una vista de juego temporal para revisar la cruz y el arma equipada. `tests/criaturas_fisica.gd` falló en 7 de 27 comprobaciones en la validación anterior; una ejecución diagnóstica temporal sin las jaulas del mapa redujo los fallos a 4, principalmente navegación y persecución del Triceratops. Esta prueba depende del estado actual del mapa y de las escenas de criaturas.

Comprobaciones manuales útiles para futuros cambios:

1. Abrir el proyecto y comprobar errores de importación, scripts y referencias.
2. Ejecutar `Mapa/main.tscn` y verificar movimiento, carrera, salto y cámara.
3. Acercarse al bate, recogerlo con E y comprobar espacio ocupado y equipamiento.
4. Cambiar entre los tres espacios y verificar la limpieza del objeto en la mano.
5. Usar el bate con clic izquierdo y comprobar la animación de golpe; el daño se aplica a futuros cuerpos que implementen `recibir_danio`.
6. Tirarlo con Q, verificar la física y volver a recogerlo.
7. Al incorporar más objetos, comprobar el comportamiento con el inventario lleno.
8. Correr hasta agotarse, descansar y usar el bate; comprobar barras y avisos.
9. Salir del suelo del mapa y caer; comprobar muerte, saldo y regreso al punto inicial.

Estas comprobaciones manuales siguen siendo una guía para revisión visual; la prueba automatizada cubre el comportamiento correspondiente sin ventana.

## Hallazgos y limitaciones actuales

- `Objetos/Bat/bat.tscn` no asigna `datos_item` por sí misma. `Mapa/main.tscn` lo asigna en la instancia inicial y el jugador lo asigna al equipar o tirar. Nuevas instancias sueltas deben recibir sus datos.
- `Objetos/Pistola/Pistola.tscn` sigue el mismo patrón para evitar una referencia circular entre escena y recurso. Sus instancias del mundo deben recibir `datos_item`.
- Se revisó una captura visual de la pistola equipada y la mira; conviene comprobar en una partida el movimiento del arma y la trayectoria de la bala mientras se apunta y se camina.
- El bate tiene daño y animación de golpe; sigue pendiente el sonido del impacto.
- Hay IA básica de criaturas, pero siguen pendientes misiones, guardado, comercio y multijugador; el saldo actual solo permite probar la penalización por muerte.
- Los dos archivos `.tmp` del jugador están versionados y no aparecen en `.gitignore`.

Resueltos: los puntos del sprint 1, incluido el componente de inventario, los datos ampliados de objetos, el golpe del bate y las animaciones de golpe/muerte.

## Reglas de código del propietario — espacio reservado

La regla de organización siguiente fue indicada por el propietario y está activa. Los demás apartados siguen disponibles para sus futuras reglas.

### Estilo y nomenclatura

<!-- Agregar aquí las reglas personales de estilo, nombres, idioma y formato. -->

### Organización del código y arquitectura

La organización obligatoria es **raíz → categoría → entidad**:

```text
Raíz/
├── Assets/                       # Modelos y texturas generales existentes
├── Mapa/
│   └── main.tscn
├── Objetos/
│   ├── ItemData.gd               # Código reutilizable de la categoría
│   ├── ItemMundo.gd
│   ├── ArmaBlancaData.gd          # Datos comunes de armas blancas
│   ├── ArmaBlanca.gd              # Conducta común de armas blancas
│   └── Bat/
│       ├── bat.tscn
│       ├── item_bat.tres
│       └── Bat_Icono.png
│   └── Katana/
│       ├── katana.tscn
│       ├── item_katana.tres
│       └── Katana_Icono.png
├── Estructuras/
│   └── Tienda/
│       └── tienda.tscn
├── Personajes/
│   ├── EstadisticasVitales.gd     # Componente reutilizable de estadísticas
│   ├── Inventario.gd              # Componente reutilizable de inventario
│   └── Player/
│       ├── player.gd
│       ├── player.tscn
│       ├── hud_jugador.gd
│       └── Temporales/            # Copias históricas conservadas
├── Enemigos/                     # Base común, araña y barras de vida 3D
├── Animales/
│   ├── AnimalPasivo.gd           # Base de criaturas que huyen
│   └── Venado/
│       ├── Venado.tscn
│       └── venado.gd
├── Dinosaurios/
│   ├── Herviboros/Triceratops/
│   │   ├── Triceratops.tscn
│   │   └── triceratops.gd
│   └── Carnivoros/Rex/
│       ├── Rex.tscn
│       └── rex.gd
└── tests/
```

- `Personajes/`, `Estructuras/`, `Objetos/`, `Enemigos/` y `Animales/` contienen directamente los scripts base o componentes reutilizables de su categoría. `Dinosaurios/` se divide en las categorías de dieta y luego por entidad.
- Cada entidad nueva tiene su propia subcarpeta dentro de la categoría correspondiente. Allí se guardan sus escenas, scripts específicos, recursos de datos y archivos exclusivos de esa entidad.
- Ejemplos futuros: `Objetos/Rifle/`, `Enemigos/Lobo/` y `Estructuras/Casa/`. La lógica común permanece en la carpeta de categoría; no se duplica en cada entidad.
- Las escenas y la lógica propias del mapa se guardan en `Mapa/`. `Assets/` conserva su organización actual para recursos gráficos generales.
- Mover cada script junto con su `.gd.uid`, y cada imagen importada junto con su `.import`; actualizar las rutas `res://`, pruebas y documentación sin cambiar los UID de las entidades existentes.
- Para mover escenas con Godot abierto, usar el panel de archivos del editor; para moverlas desde fuera, guardar y cerrar primero el editor. Actualizar sus rutas de escenas abiertas e historial y regenerar la caché de recursos cuando sea necesario, para que no vuelva a guardar copias en las ubicaciones antiguas.
- Validar tanto la reapertura del editor como el arranque desde `project.godot`, y comprobar que las escenas trasladadas no reaparezcan en la raíz.
- La raíz conserva configuración y documentación; las pruebas se guardan en `tests/`.

<!-- Agregar aquí otras reglas sobre arquitectura y responsabilidades. -->

### Entradas, física y sistemas de juego

<!-- Agregar aquí las reglas para controles, colisiones, inventario y mecánicas. -->

### Recursos gráficos e interfaz

<!-- Agregar aquí las reglas sobre importación, modelos, escalas, animaciones y HUD. -->

### Pruebas y criterios de aceptación

<!-- Agregar aquí las verificaciones requeridas para futuros cambios. -->

### Git y entrega de cambios

<!-- Agregar aquí las reglas sobre ramas, commits y entrega del trabajo. -->

### Otras reglas

<!-- Agregar aquí cualquier otra instrucción del propietario. -->
