# Colisiones de instancias de Terrain3D

Corrección inicial: 11 de noviembre de 2026. Revisión de contenido y pruebas: 13 de noviembre de 2026.

## Cierre vigente de fase 1 — 13 de noviembre

Actualización posterior de criaturas: el generador registra excepciones por RID para las criaturas del grupo `PasoAmbiental`. Solo las cuatro escenas gigantes activan esa capacidad; las formas originales, suelo, capas y máscaras se conservan. Regenerar libera los RID anteriores y aplica las excepciones a los nuevos. El mapa independiente de navegación de gigantes omite las instancias e incluye edificios y terreno. Véase [CRIATURAS.md](CRIATURAS.md). La consulta de prueba del cactus ahora excluye el RID del suelo cuando lo oculta en pendiente; sigue comprobando su colisión física.

`tests/terrain_colisiones.gd` actualizado: **68/68**, incluidos cactus, regeneración y liberación. Terrain3D ahora usa **Full Game (`collision_mode = 3`)**: conserva colisión de suelo en todas las regiones y evita que criaturas, recursos o cofres alejados de la cámara caigan fuera del radio dinámico. No se restauró la caja plana, que fue retirada por el propietario. El relieve se conserva.

La navegación ya se genera offline mediante `tests/preparar_navegacion.gd` y se guarda en `Estructuras/Mapa/Navegacion.res`, incorporando también las formas estáticas del generador. Editar estas formas o pintar nuevas instancias requiere regenerar navegación además de las colisiones. Integración física del mapa 33/33 y criaturas 27/27; rendimiento y capturas en PROGRESO.md. Los recuentos de 5,151 instancias físicas, 5,828 formas y 911 cuerpos se mantienen. Las secciones siguientes son registros anteriores al cierre.

## Registro previo del 13 de noviembre de 2026

El catálogo y la distribución cambiaron después de la validación del día 11. **ID 3 ahora es Cactus con escena y colisión; ID 7 sigue siendo tarjeta generada.** No se debe excluir el cactus por la descripción histórica siguiente.

La ejecución actual de `tests/terrain_colisiones.gd` da **64/66**: conserva una expectativa que clasifica el ID 3 como decorativo y otra que exige siete tipos físicos colocados. Ahora son ocho: Arbol2, ArbolMuerto, Cactus, Roca1, Roca2, Roca3, Pino1 y Tocon. Deben actualizarse esas expectativas y ampliar la consulta física al cactus; en esta revisión solo se documenta el resultado.

Recuento actual medido: **30,691 instancias**, **5,151 físicas**, **25,540 sin colisión del generador**, **5,828 formas** en **911 cuerpos**. Palmera tiene forma pero sigue sin instancias colocadas. PinoNevado tiene escena propia, aunque aún no está en el catálogo. Hay 15 Mesh Assets, incluido CaminoRoca en ID 14, que no aporta colisión mediante el generador.

Main arrancó 180 fotogramas sin errores al repetirlo fuera del entorno restringido. Las pruebas dentro del sandbox emitieron un error de lectura de certificados de Windows que desapareció en esa repetición. No se midieron nuevos tiempos de regeneración ni FPS. Registros: `.godot/revision-documentacion-terrain.log`, `.godot/revision-documentacion-main.log` y `.godot/revision-documentacion-snapshot.log`.

Las secciones siguientes describen la corrección y medición del **11 de noviembre**. Sus IDs 3/7, siete tipos y recuentos son antecedentes. La arquitectura y configuración del generador siguen aplicando; sus hashes y comparación con respaldo corresponden a aquella intervención, no a una identidad del terreno actual con ese respaldo.

## Registro de la corrección del 11 de noviembre

## Causa

Godot ejecutado: **4.7.2.stable.mono.official.ed1daf0bf**. Terrain3D instalado:
**1.1.0**, confirmado en `addons/terrain_3d/plugin.cfg` y mediante
`Terrain3D.get_version()`. La extensión declara Godot 4.5 como mínimo.

Los Mesh Assets **3 y 7** son tarjetas generadas (`generated_type = 1`).
Es válido que no tengan `scene_file`. El script comunitario llamaba
`asset.scene_file.instantiate()` incondicionalmente en la línea 54.
Al llegar al asset 3 fallaba, interrumpía la extracción y después accedía a
índices inexistentes de la lista incompleta. No era un fallo de Mono ni una
escena de árbol rota. La API `scene_file` sigue disponible.

Además, el script solo obtenía la primera forma hija de la raíz, sumaba un
desplazamiento sin rotarlo/escalarlo y descartaba rotaciones, escalas, formas
adicionales y filtros de las escenas. Roca1 y Roca3 tienen dos formas cada una.
Regenerar también creaba otro cuerpo sin liberar el anterior.

## Implementación

- `Estructuras/Mapa/Terrain3DInstanceColliders.gd` inspecciona cada escena una
  vez por generación, fuera del árbol, y conserva todas las formas habilitadas
  cuyo padre es un `StaticBody3D`. Admite tanto raíz estática como raíz
  `Node3D` con cuerpos estáticos descendientes. Las escenas originales no cambian.
- Omite escenas sin formas, tarjetas generadas, formas vacías y
  transformaciones singulares o no finitas. Las referencias inválidas producen
  una advertencia con ID/nombre; una tarjeta generada válida solo aparece si
  se activa `Debug Print`.
- Lee `Terrain3D.assets.mesh_list` y
  `Terrain3D.data.get_regions_active()[...].instances[mesh_id][cell][0]`.
  Son las transformaciones persistidas de instancias, independientes del LOD
  visible. No modifica las regiones.
- Compone la traslación de región (incluido `vertex_spacing`), la transformación
  completa de instancia y la de la forma. Terrain3D 1.1 extrae el mesh de LOD0
  sin conservar las transformaciones de los nodos de la escena: por eso expresa
  las formas en el espacio de ese mesh mediante
  `instancia_global * inversa(mesh_en_escena) * forma_en_escena`.
  Así se conservan las relaciones visuales incluso en ArbolMuerto, Roca3 y
  Tocon, cuyas jerarquías tienen ajustes.
- Usa cuerpos estáticos de `PhysicsServer3D`, agrupados por celdas de 32 m y
  propiedades físicas. Conserva capas, máscaras, prioridad, material físico
  y recursos de forma. No instancia modelos ni nodos físicos por objeto.
- Libera los RID antes de regenerar y al salir del árbol. Deduplica formas
  idénticas y evita dos generadores activos sobre el mismo Terrain3D.
- Dibuja las formas de depuración con un MultiMesh por recurso de forma,
  solamente al arrancar con `Formas de colisión visibles` activado.

Las primitivas usan las reglas de escala del motor físico, igual que una
`CollisionShape3D` normal. Conviene evitar jerarquías que produzcan cizallamiento
o escalas degeneradas; las pruebas incluyen escala no uniforme de una caja.

La selección de meshes y el formato de regiones se contrastaron con la API
instalada y el [código oficial del Instancer](https://github.com/TokisanGames/Terrain3D/blob/main/src/terrain_3d_instancer.cpp)
y de [Terrain3DMeshAsset](https://github.com/TokisanGames/Terrain3D/blob/main/src/terrain_3d_mesh_asset.cpp).
La rama principal puede avanzar respecto a la versión instalada.

## Configuración

El mapa ya enlaza `ColisionesVegetacion.terrain` con su Terrain3D y no requiere
reasignar los assets actuales. Árboles, rocas y tocones aportan las formas de sus
escenas. Planta1, Planta2, Planta3, Ramita y las tarjetas quedan sin colisión.
Palmera proporciona su forma, aunque actualmente no tiene instancias colocadas.

Para un asset futuro sin escena recuperable, asignar en el generador
`Collider Scenes` una entrada `ID de Mesh Asset → PackedScene`. Puede ser una
escena física sin mesh; en ese caso sus formas deben estar en coordenadas del
mesh visual. No sustituye ni vuelve a distribuir el asset.
Actualizar estas entradas si se cambian deliberadamente los IDs del catálogo.
`Excluded Asset Ids` permite excluir expresamente un tipo.

`Use Scene Collision Filters` conserva los filtros originales por defecto.
Al desactivarlo se usan `Collision Layer` y `Collision Mask` del generador.
La máscara del personaje debe incluir la capa del obstáculo.

La generación ocurre al cargar. Si otro script pinta, elimina o mueve instancias
durante una partida, debe llamar después a `generate_instance_collisions()`;
no hay sondeo por fotograma. Con `On Ready = false`, llamarlo explícitamente
cuando los datos estén disponibles. `free_instance_collisions()` libera todo.

## Texturas y archivos

- `Estructuras/Mapa/Mapa.tscn` enlaza el nuevo
  `Estructuras/Mapa/TerrainAssets.tres`. Se externalizó únicamente el catálogo;
  se conservaron UID, nodos, entorno, material, propiedades del terreno e IDs.
- `Texturas/Roca1/normal_terrain.res` y
  `Texturas/Nieve/normal_terrain.res`, bajo `Estructuras/Mapa/`, contienen
  las normales antes incrustadas, con mipmaps. Se verificó que los bytes del
  nivel original de cada imagen se conservaron. No se sustituyeron por otras
  texturas ni se borraron imágenes fuente.
- Se activó `mipmaps/generate=true` en los diez `.import` correspondientes a
  los seis albedos y cuatro normales existentes de Pasto, Tierra, Piedras,
  Arenas, Roca1 y Nieve. Roughness no se usa en este catálogo y no se cambió.
- `tests/terrain_colisiones.gd` contiene las pruebas de regresión.

Las advertencias de mipmaps, normales 4/5 incrustadas y
`free_editor_textures` quedaron resueltas en el arranque del mapa.
No es necesario desactivar `free_editor_textures` ni cambiar el código interno
de Terrain3D. Si el editor estaba abierto, aceptar la recarga desde disco de los
archivos modificados; evitar guardar encima una copia anterior en memoria.

## Comprobaciones ejecutadas

Ejecutar desde la raíz con Godot Mono instalado (ajustar ruta si cambia):

```powershell
& 'C:/Program Files/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe' --headless --path . --script tests/terrain_colisiones.gd
```

Resultado: **66 comprobaciones, 0 fallos**, con Jolt.
Incluyen consultas físicas sobre los siete tipos colocados, un barrido de
`CharacterBody3D` de radio 0.3 bloqueado por un obstáculo, filtros, jerarquía,
escala, rotación, región negativa con spacing 1.75, dos formas por roca,
escenas alternativas sin mesh, escena vacía, forma vacía/desactivada, escala
cero, deduplicación, regeneración, depuración y liberación.
Las cuatro advertencias provocadas por casos inválidos de prueba son esperadas.

Estado del mapa: **30 904 instancias**, de las cuales **26 541 decorativas**
no generan colisiones. Las **4 363 físicas** generan **4 959 formas** en
**722 cuerpos**. Una regeneración medida sin dibujo de depuración tardó
aproximadamente 80–90 ms en este equipo; no equivale a una medición de FPS.
Se prefirió conservar los obstáculos de todo el mapa para que jugadores,
enemigos y objetos físicos compartan las mismas colisiones. No se implementó
activación por proximidad: el coste actual permite evitar esa complejidad.

La escena principal arrancó durante 180 fotogramas sin errores ni las
advertencias reportadas. Las 16 regiones de DataMap conservan sus SHA-256
iniciales. Ya tenían cambios del propietario antes de esta tarea; se conservaron.
Se verificó también que el bloque de nodos del mapa es idéntico al respaldo,
excepto por el enlace al catálogo externo.

Registros locales: `.godot/terrain-colisiones-tests.log` y
`.godot/terrain-main-startup.log`.
Respaldo previo: `.godot/codex-terrain-collisions-before/`, con script original,
mapa, diez ajustes de importación y huellas de regiones. Mientras se conserve
esa carpeta, se pueden restaurar esos archivos para volver al estado previo;
los nuevos recursos pueden quedar sin referencias. No usar un reset global,
que perdería las modificaciones de terreno que ya existían.

## Revisión manual en Godot

1. Recargar los archivos desde disco y activar
   **Depurar → Formas de colisión visibles** antes de ejecutar con F6/F5.
2. Recorrer árboles, pinos, tocones y las tres rocas. Sus formas deben verse
   en color turquesa y seguir la inclinación, escala y posición del objeto.
   En Roca1 y Roca3 deben verse ambas formas.
3. Caminar y correr contra troncos y rocas desde varios lados: el personaje
   debe quedar detenido o deslizarse por su superficie. Comprobar también
   objetos inclinados y regiones alejadas del punto inicial.
4. Atravesar césped y plantas decorativas: no deben bloquear al personaje
   ni mostrar formas del generador.
5. Reiniciar y cambiar de escena varias veces. Opcionalmente activar
   `Debug Print` para revisar los recuentos; regenerar no debe aumentarlos.
6. Desactivar la depuración, reiniciar y medir FPS/tiempo de física durante
   un recorrido largo. Quedan pendientes esa valoración visual y la medición
   de rendimiento con renderizado en una partida completa.

La malla de navegación de IA es independiente de estas colisiones; esta tarea
no recalcula navegación ni cambia control, combate o inventario.
