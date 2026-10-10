# AGENTS.md — Caza2R

## Propósito y alcance

Este archivo reúne el contexto técnico del proyecto para futuros trabajos en este repositorio. Aplica a la carpeta raíz y sus subcarpetas. La sección final queda reservada para las reglas de código que añadirá personalmente el propietario.

Análisis inicial: 8 de octubre de 2026. Actualizado tras implementar vida, stamina y reaparición en el sprint 1 y organizar las carpetas por categoría y entidad. La información describe los archivos disponibles y la implementación observada; no constituye una especificación completa del diseño del juego. Se validaron escenas y comportamiento mediante Godot sin ventana; no se inspeccionó visualmente cada modelo 3D.

## Resumen del proyecto

- Nombre configurado: **Caza2R**.
- Juego 3D en etapa de prototipo, con control de cámara mediante ratón, movimiento, salto, animaciones e inventario de tres espacios.
- Motor: Godot. `project.godot` declara las características `4.7` y `Forward Plus`; esto describe la configuración guardada, sin confirmar la versión instalada.
- Lenguaje implementado: GDScript, con componentes reutilizables para objetos y estadísticas vitales.
- Física: `Jolt Physics`.
- Controlador de renderizado configurado para Windows: `d3d12`.
- Escena principal configurada: `res://Mapa/main.tscn`; la escena conserva el UID `uid://l3wkc3qab7n2`.
- Existe una sección `[dotnet]` con `project/assembly_name="Caza2R"`, pero no se encontraron scripts C#, soluciones ni proyectos .NET.
- No hay autoloads declarados ni complementos en una carpeta `addons`.

El nombre y los recursos sugieren una temática de caza, pero todavía no hay un sistema de caza implementado en los scripts revisados.

## Organización de archivos

| Ruta | Contenido y función |
| --- | --- |
| `project.godot` | Configuración del motor, escena inicial, entradas, física y renderizado. |
| `Mapa/main.tscn` | Escenario principal y composición de instancias. |
| `Personajes/Player/player.tscn` | Jugador, modelo animado, cámara, colisión, árbol de animación y HUD. |
| `Personajes/Player/player.gd` | Movimiento, cámara, inventario, equipamiento, lanzamiento y actualización del HUD. |
| `Personajes/EstadisticasVitales.gd` | Componente reutilizable de vida, stamina, daño, curación y regeneración. |
| `Personajes/Inventario.gd` | Componente reutilizable de tres espacios, selección y señales de cambio. |
| `Personajes/Player/hud_jugador.gd` | Barras, valores de estadísticas, dinero y mensajes del jugador, actualizados por señales. |
| `Objetos/ItemData.gd` | Clase de recurso con los datos de un objeto. |
| `Objetos/ItemMundo.gd` | Clase de objeto físico que permite recogerlo y ejecutar una acción. |
| `Objetos/ArmaBlancaData.gd` | Datos reutilizables de daño, alcance, espera y animación de armas blancas; extiende `ItemData`. |
| `Objetos/ArmaBlanca.gd` | Objeto cuerpo a cuerpo con recogida/equipamiento y aplicación de daño; extiende `ItemMundo`. |
| `Objetos/Bat/bat.tscn` | Bate físico con modelo, colisión y área de recogida. |
| `Objetos/Bat/item_bat.tres` | Único recurso de objeto configurado: nombre, icono y escena del bate. |
| `Objetos/Katana/katana.tscn` | Katana física con el comportamiento reutilizable de armas blancas. |
| `Objetos/Katana/item_katana.tres` | Datos de la katana: daño 50, stamina 15 e icono propio. |
| `Estructuras/Tienda/tienda.tscn` | Modelo de tienda con cuerpo estático y colisiones. |
| `Objetos/Bat/Bat_Icono.png` | Icono del bate para el inventario. |
| `tests/sprint1.gd` | Comprobaciones de equipamiento, iconos, acciones de entrada y bloqueo de interfaces. |
| `tests/vitales.gd` | Comprobaciones de regeneración, consumo, agotamiento, muerte, penalización y vacío. |
| `tests/combate.gd` | Receptores temporales para comprobar daño, alcance, obstáculos y animaciones de golpe/muerte. |
| `Assets/` | Modelos 3D y texturas, organizados por categoría. |
| `icon.svg` | Icono de la aplicación. |
| `*.gd.uid` | Identificadores de los scripts gestionados por Godot. |
| `*.import` | Configuración de importación de modelos e imágenes. |
| `.godot/` | Caché local y archivos generados por Godot; ignorados por Git. |
| `Personajes/Player/Temporales/player.tscn700548706.tmp`, `Personajes/Player/Temporales/player.tscn726921622.tmp` | Archivos temporales existentes, también versionados; no son la escena del jugador activa. |

## Escenas y relaciones

### `Mapa/main.tscn`

La raíz es un `StaticBody3D`. Incluye un suelo verde de 100 × 100 unidades mediante `PlaneMesh`, una colisión `BoxShape3D` y una luz direccional.

Instancia los siguientes elementos:

- `Player`: `Personajes/Player/player.tscn`.
- `Pinos`: `Assets/Naturaleza/Pinos.glb`.
- `Arboles y rocas`: `Assets/Naturaleza/Arboles y rocas.glb`.
- `Root Scene`: `Assets/Estructuras/Casa.glb`.
- `Bat`: `Objetos/Bat/bat.tscn`, con `datos_item` asignado a `Objetos/Bat/item_bat.tres` desde esta escena.
- `Katana`: `Objetos/Katana/katana.tscn`, con `datos_item` asignado a `Objetos/Katana/item_katana.tres` desde esta escena.
- `Willy`: modelo `Assets/Animales/T-Rex.glb`.
- `Tienda`: `Estructuras/Tienda/tienda.tscn`.

No hay un script propio para la escena principal ni lógica de IA asociada al T-Rex en los archivos de código revisados.

### `Personajes/Player/player.tscn`

- Raíz `Player`, de tipo `CharacterBody3D`, con `Personajes/Player/player.gd`.
- Modelo `Personaje`, instancia de `Assets/Personaje/PersonajeMasculino.glb`.
- Colisión de cápsula: radio 0.3, altura 1.7.
- `Camera3D` sigue el hueso `Head` mediante `CameraCabeza`; el soporte suaviza al 25 % los movimientos de animación y el pivote limita la inclinación vertical a ±80 grados.
- `AnimationTree` con máquina de estados y enlace al `AnimationPlayer` del modelo.
- `BoneAttachment3D` dentro del esqueleto, unido al hueso `Middle1.R`, índice 39.
- HUD en `CanvasLayer/HUD/HBoxContainer`, anclado abajo al centro, con `Slot1`, `Slot2` y `Slot3`; cada espacio es un `Panel` de tamaño mínimo 64 × 64 con un `TextureRect` para su icono. El HUD deja pasar los eventos del ratón.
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

Cambiar la jerarquía afecta a estas referencias. Los estados de locomoción se llaman exactamente `CharacterArmature|Idle`, `CharacterArmature|Walk` y `CharacterArmature|Run`; sus transiciones usan fundidos de 0.2 segundos. `CharacterArmature|Sword_Slash` y `CharacterArmature|Death` son estados de acción que el controlador inicia directamente. `AnimationTree` se procesa en física para acompañar el instante de impacto.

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
- Selecciona Idle, Walk o Run según movimiento y carrera. No implementa un estado específico de salto.
- `Inventario` conserva los tres espacios y el espacio activo. `player` mantiene atajos de compatibilidad para `barra_herramientas` y `slot_activo`, pero ya no almacena ese estado.
- `agregar_item()` ocupa el primer espacio libre y devuelve éxito o fracaso. Si llena el espacio activo, equipa el objeto.
- `cambiar_slot_activo()` actualiza el HUD y el objeto visible en la mano.
- `equipar_item_actual()` instancia `escena_mundo`, congela los cuerpos rígidos, desactiva sus colisiones directas y la detección de sus áreas directas, y añade la instancia a la mano.
- La transformación al equipar procede de `ItemData`: posición, rotación en grados y escala. El recurso del bate conserva posición `(-0.005, 0.001, -0.0001)`, rotación Z de 90 grados y escala `(0.01, 0.01, 0.01)`.
- Antes de añadir a la mano un `ItemMundo`, le asigna `datos_item` y activa `esta_equipado`. El objeto tirado es una instancia nueva con física y bandera desactivada.
- `abrir_interfaz(control)` y `cerrar_interfaz()` gestionan un `Control` activo y el ratón. Mientras hay interfaz, bloquean movimiento, carrera, salto, cámara, ataque, selección, recogida y lanzamiento. La gravedad y el mundo siguen activos; no es una pausa global.
- Ocultar o eliminar la interfaz activa restaura los controles. Las futuras tiendas e inventarios deben abrir sus paneles mediante esta API del jugador.
- `tirar_objeto_activo()` instancia un `RigidBody3D` en la escena actual, le asigna los datos, lo coloca 1.5 unidades delante y 1 unidad por encima del jugador, y aplica un impulso hacia delante con componente vertical.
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
- Por ahora la casa es la posición y orientación globales guardadas al iniciar el personaje. Reaparecer restaura ambas, la cámara, la vida y la stamina; conserva inventario y equipamiento y elimina la velocidad de caída.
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
| `peso` | `float` | Peso unitario preparado para la mochila. |
| `precio` | `int` | Valor base preparado para comercio. |
| `maximo_pila` | `int` | Límite de unidades por pila, preparado para el sprint 3. |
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
| E | `ui_accionar` | Recoger un objeto cercano. |
| Q | `ui_tirar` | Tirar el objeto del espacio activo. |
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
- El bate tiene daño y animación de golpe; siguen pendientes enemigos jugables y sonido del impacto.
- Están pendientes IA, misiones, guardado, comercio y multijugador; el saldo actual solo permite probar la penalización por muerte.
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
├── Enemigos/                     # Preparada para futuras entidades
└── tests/
```

- `Personajes/`, `Estructuras/`, `Objetos/` y `Enemigos/` contienen directamente los scripts base o componentes reutilizables de su categoría.
- Cada entidad nueva tiene su propia subcarpeta dentro de la categoría correspondiente. Allí se guardan sus escenas, scripts específicos, recursos de datos y archivos exclusivos de esa entidad.
- Ejemplos futuros: `Objetos/Pistola/`, `Enemigos/Lobo/` y `Estructuras/Casa/`. La lógica común permanece en la carpeta de categoría; no se duplica en cada entidad.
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
