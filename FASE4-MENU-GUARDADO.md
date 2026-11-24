# Fase 4 · Menú, pausa y partidas de Caza2R

## Jugar desde el proyecto

Instala un SDK .NET compatible con .NET 8. Compila con `dotnet build Caza2R.sln`, abre `project.godot` en **Godot 4.6.1 .NET** y pulsa F5. La escena inicial es `Interfaz/Menu/MenuPrincipal.tscn`. La escena de juego sigue en `Mapa/main.tscn`.

Nueva partida crea un guardado de Día 1 en la ranura elegida. Continuar selecciona el principal válido con la fecha UTC más reciente. En un empate gana el número de ranura menor. Cargar partida permite elegir entre las tres y recuperar una copia de respaldo. Sobrescribir una ranura ocupada, reparar el archivo principal y abandonar progreso sin guardar presentan una confirmación con opción de cancelar.

## Qué recupera una ranura

| Parte | Comportamiento al cargar |
| --- | --- |
| Jugador | Vida y stamina actuales, agotamiento de carrera y dinero. Los tiempos de espera para regenerarse empiezan al cargar. |
| Inventario | 23 posiciones exactas, incluidas las vacías, tres posiciones rápidas, una unidad por casilla y 30 kg máximos. El índice activo determina la única representación en la mano. |
| Armas | ID estable del tipo de artículo, cargador, cartuchos ya apartados, microsegundos restantes de recarga y de cadencia. Cada unidad recupera su propio recurso. La reserva ya descontada y la recarga avanzan juntas al continuar. |
| Munición | Reservas independientes identificadas por su categoría. Siguen vigentes los máximos de 15/200/30/40. |
| Jornada | Día abierto y acumuladores de bajas, botín por recurso, ventas, compras y dinero recuperado. La restauración actualiza el HUD sin cerrar la jornada. La marca de botín contabilizado viaja con el recurso. |
| Ubicación | El punto inicial del pueblo o el marcador de Casa6 si estaba activado. Se sincronizan la cámara y el último suelo seguro. El guardado exige un jugador vivo dentro de `ZonaSegura`. |
| Pertenencias | Cada mochila de muerte conserva su posición, selección y contenido, incluso vacía. El dinero físico recuperable conserva su importe y posición. |
| Campo | Arranca un solo spawner para el día cargado. Los encuentros se reconstruyen gradualmente según las tres zonas. Se descartan cadáveres, proyectiles, botín y objetos sueltos del campo. La interfaz explica esta regla antes de guardar o cargar. |
| Suministros iniciales | Los siete objetos únicos del inicio tienen identificador estable. La carga retira los que ya faltaban, aunque se hubieran consumido, vendido o soltado. Las cajas reutilizables conservan su mecánica. |

## Disco y recuperación

`Sesion` coordina las transiciones de escena, la ranura activa y la comprobación de la zona segura. `EstadoPartida.gd` construye y valida los datos con las reglas de inventario, vitales, munición y catálogo. `ArchivoRanuras.cs` gestiona el disco. La reconstrucción utiliza un mundo recién inicializado y publica el inventario una sola vez.

Cada principal se encuentra en `user://partidas/ranura-N.sav`, con **formato 1**. En Windows, la ruta habitual comienza en `%APPDATA%/Godot/app_userdata/Caza2R/`. La cabecera contiene la firma de ocho bytes `CAZA2RSV`, la versión de 32 bits y el SHA-256 del contenido. El contenido es un diccionario Variant binario con ranura, marca UTC en milisegundos y estado. La codificación conserva enteros de 64 bits y vectores. Los objetos de Godot se reconstruyen exclusivamente desde el catálogo del juego.

1. Se valida la instantánea completa. Un cerrojo de archivo exclusivo serializa los escritores de cada ranura. El sello del principal debe seguir coincidiendo con el seleccionado por el jugador.
2. Se escribe el temporal en el mismo directorio, se vacía el búfer a disco y se vuelve a leer. Se comprueban firma, versión, huella, metadatos y reglas de juego, incluidos peso, casillas compatibles y cartuchos pendientes.
3. En la primera escritura se renombra el temporal. En las siguientes se usa `File.Replace`. Un principal válido pasa a `.bak`. Al reparar un principal dañado se conserva la copia válida. El temporal se limpia al terminar. Un temporal dejado por una interrupción se ignora al listar y se reutiliza en la siguiente escritura.
4. Un principal ilegible o incompatible se identifica en su tarjeta. Si existe respaldo válido, el jugador ve su día y fecha antes de recuperar. Si ambos fallan, permanece en el menú y puede crear otra partida mediante confirmación. La versión 1 es el primer formato publicado por este proyecto.

La huella comprueba integridad accidental. El formato admite hasta 16 MiB por archivo. Un problema de escritura, un sello cambiado o una sustitución no admitida por el volumen produce un mensaje y conserva las copias anteriores.

Una huella correcta también puede acompañar un Variant truncado. La inspección comprueba el tipo decodificado y conserva el sello del archivo si el decodificador devuelve un valor inválido o lanza una excepción de datos. El menú puede ofrecer la copia válida de esa ranura.

## Menú, pausa y audio

El fondo 3D reutiliza murallas, casas, árboles, pinos, hierba, rocas y una textura del terreno. Se construye un relieve de presentación y se agrupan las mallas repetidas de vegetación. El menú usa cámara fija, luz cálida, título oficial y un degradado lateral. El árbol de presentación carece de Terrain3D, navegación, jugador, combate y criaturas. La escena de destino se prepara con la carga en segundo plano de Godot.

Escape abre la pausa global. Si ya hay inventario, casa o comercio, el primer Escape cierra esa interfaz. Los controles del menú funcionan durante la pausa. El reloj monotónico compartido de armas excluye el tiempo pausado, también para ejemplares guardados o soltados. El ambiente y la pista musical conservan la reproducción. La música se atenúa durante la pausa. Los efectos del juego se suspenden y la interfaz reutiliza una sola voz para `SonidoMenuAccion.ogg`.

Los controles de volumen general, música, ambiente y efectos aplican porcentajes sobre la mezcla original de `AudioMundo`. Las preferencias se conservan en `user://audio.cfg`, compartidas por las tres partidas.

## Archivos de esta fase

| Área | Archivos |
| --- | --- |
| Proyecto .NET y entrada | Nuevos `Caza2R.csproj`, `Caza2R.sln`. Actualizado `project.godot`. |
| Almacenamiento | Nuevos `Partidas/ArchivoRanuras.cs`, `EstadoPartida.gd`, `Sesion.gd` y `RelojJuego.gd`, junto a sus UID. |
| Presentación | Nuevos `Interfaz/Menu/MenuPrincipal.tscn`, `Menu.gd` y `Paisaje.gd`, con los UID de los scripts. |
| Jugador, pausa y casa | `Personajes/Player/player.tscn`, `player.gd`, `ui_casa.gd`, `hud_jugador.gd`, `Personajes/EstadisticasVitales.gd` e `Inventario.gd`. |
| Mundo y pertenencias | `Mapa/main.tscn`, `Mapa/SistemaDias.gd`, `Objetos/ItemMundo.gd`, `ArmaFuegoData.gd`, `GeneradorObjetos.gd`, `Mochila/MochilaMuerte.gd`, `Recursos/RecursoMundo.gd`, `Bat/bat.tscn`, `Katana/katana.tscn`. |
| Audio | `Sonidos/AudioMundo.gd`. Se reutilizan las pistas y efectos existentes. |
| Pruebas | Nuevos `tests/fase4.gd` y `tests/fase4_menu.gd` con sus UID. Actualizados `sprint1.gd`, `sprint2_cierre.gd`, `armas_fuego.gd`, `combate.gd`, `criaturas.gd`, `inventario.gd` y `sprint3_recorrido.gd` en `tests/`. |
| Seguimiento | Este informe, `AGENTS.md`, `FLUJO-TRABAJO.md`, `manual_usuario.md`, `PROGRESO.md` y `pruebas.md`. |

## Reproducir las pruebas

El estado de aceptación de la entrega y los resultados del 22 de noviembre figuran en [Fase4.md](Fase4.md) y [pruebas.md](pruebas.md).

Usar el ejecutable de consola Mono de Godot 4.6.1. Elegir un número de serie nuevo para la primera orden. La segunda debe usar exactamente el mismo número y un proceso diferente. Las pruebas trabajan bajo `user://pruebas-fase4/` y usan preferencias de audio propias.

```text
dotnet build Caza2R.sln
godot --headless --path . --import
godot --headless --path . --script res://tests/fase4.gd -- --serie=123456
godot --headless --path . --script res://tests/fase4.gd -- --serie=123456 --reabrir
godot --path . --script res://tests/fase4_menu.gd -- --capturas --muestra=123456 --probar-salida
```

Para la aceptación humana, iniciar desde F5, escoger una ranura vacía, comerciar y gastar munición, dormir y regresar al pueblo. Guardar desde Escape o Casa6, salir, abrir el juego de nuevo y comparar el día, las pertenencias y el saldo. Probar también Escape durante un encuentro y escuchar la transición entre menú, pausa y mundo. La exportación distribuible y la sesión de equilibrio de 30–45 minutos corresponden a la fase 5.
