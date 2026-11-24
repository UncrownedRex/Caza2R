# Spawn, respawn y actividad de criaturas

## Estado vigente tras fase 3 — 21 de noviembre de 2026

El mismo administrador ahora usa tres `ZonaPeligro` con límites, pesos de población y especies. Conserva objetivo **60**, tamaños 50/30/20, física original y activación 100/110 m. La elección de especie es ponderada dentro de cada tamaño y zona; el selector sin zona mantiene la distribución anterior. No se cambian las regiones ni las mallas de navegación. Cada registro guarda su zona y día; `estado_poblacion()` distingue vivos/activos/inactivos/cadáveres/pendientes. El límite total incluye todos los cuerpos registrados.

Dormir prepara renovación gradual: un vivo antiguo lejano por intervalo, sin muerte, botín ni bajas. Los cercanos conservan su estado hasta alejarse. Solo salir libera plaza y mantiene la espera de 2 s para reponer en la misma zona, con el día más reciente. Varios descansos coalescen y no crean colas adicionales. Cadáveres, botín y mochilas conservan sus ciclos independientes. Configuración, coordenadas, rutas verificadas y límites en [FASE3-ENCUENTROS-DIAS.md](FASE3-ENCUENTROS-DIAS.md). Las secciones siguientes conservan su fecha y pueden describir uniformidad de especies o días aún pendientes.

Actualización del 21 de noviembre: seguridad funcional integrada en fase 2. `ZonaSegura` excluye apariciones con margen físico, descarta objetivos protegidos, corta persecución/ataques y evita daño por proyectiles pendientes. Tras el ajuste de rendimiento, la población objetivo es 60; se conservan activación por distancia, capas, formas y rutas. Detalles en [FASE2-ECONOMIA-AUDIO.md](FASE2-ECONOMIA-AUDIO.md). Los registros anteriores describen su fecha original.

Implementación del 14 de noviembre de 2026. Amplía las escenas y conductas descritas en [CRIATURAS.md](CRIATURAS.md).

## Integración y responsabilidades

`Mapa/main.tscn` instancia `Mapa/SpawnCriaturas/SpawnCriaturas.tscn`. Las cuatro instancias manuales de Araña, Venado, Triceratops y Rex se retiraron de main; sus escenas originales siguen disponibles y no se eliminó ninguna especie. Terreno, catálogo de vegetación, colisiones globales y mallas de navegación no se modificaron.

- `Mapa/CreatureSpawnManager.gd`: catálogo, sorteo, colocación, población y vacantes de respawn.
- `Mapa/CreatureActivationManager.gd`: registro y comprobación central de distancias por temporizador.
- `Mapa/EspecieCriatura.gd`: datos editables de escena, tamaño, ID, escala y habilitación de aparición.
- `Enemigo.gd` y sus derivados conservan IA, movimiento, combate, vida, animaciones, muerte y loot. La base incorpora la API común `establecer_actividad()` y `altura_generacion()`; Avispa devuelve su altura de vuelo mediante esta última.

No hay un administrador por especie/categoría, ni comprobaciones individuales de distancia por fotograma. Cada criatura generada se registra inmediatamente antes de su primer paso de física.

## Catálogo y probabilidades

Cada especie tiene un recurso `spawn_<especie>.tres` en su carpeta. La lista `species` del administrador enlaza los 14 recursos:

| Tamaño inicial | Especies | Peso |
| --- | --- | --- |
| Pequeña | Araña, Avispa, Zombie | 50 |
| Mediana | Alpaca, Vaca, Venado, Parasaurio, Reno, Toro, Velociraptor | 30 |
| Grande | Rex, Triceratops, Brontosaurio, Estegosaurio | 20 |

El tamaño es una clasificación configurable para el sorteo, independiente de la conducta pasiva, neutral o agresiva. Venado conserva escala de colocación 0.6 y Triceratops 0.5, como sus anteriores instancias en main; las otras especies usan 1. Los modelos y escalas internas de las escenas permanecen intactos.

Primero se sortea tamaño con los pesos 50/30/20; después se elige uniformemente una especie habilitada de ese tamaño. Son probabilidades por selección, no cuotas exactas de 25/15/10 ni garantía de un ejemplar de cada especie en cada partida. Las 14 están registradas y pueden aparecer. Un tamaño sin especies elegibles queda fuera y se renormalizan los pesos restantes; con todos los pesos a cero se espera sin bloquear. Cada vacante conserva la especie sorteada durante sus reintentos de posición, evitando favorecer a las especies más fáciles de colocar. Las otras vacantes pueden continuar llenándose; una especie retirada o con recurso inválido vuelve a sortearse.

## Colocación y distribución

El administrador lee las regiones activas de Terrain3D y construye zonas de 128 m dentro de sus límites reales. No supone que el mapa sea una caja centrada en cero ni considera válidos los huecos entre regiones. Prefiere zonas menos ocupadas mediante un peso inverso a su ocupación y aplica una espera corta a las que fallan. Las zonas válidas más ocupadas conservan una oportunidad de selección para evitar que las vacías pero inaccesibles acaparen los intentos.

Para cada especie obtiene y conserva un perfil de sus formas físicas originales, transformaciones, huella de apoyo y radio de separación. El perfil se reconstruye si cambia la escena o escala del recurso. Se consulta la altura y normal mediante la API de Terrain3D; nueve muestras bajo la huella comprueban pendiente, huecos y variación de alturas. También se verifican los extremos de la criatura, cercanía a la navegación y distancia respecto al jugador y los ejemplares ya registrados.

La altura terrestre parte del apoyo más alto y del extremo inferior real del cuerpo, con 4 cm de margen. La Avispa aparece directamente a sus 3 m sobre el suelo. Una consulta física por cada forma original rechaza intersecciones con terreno, árboles, rocas, edificios, criaturas y objetos físicos. Esta validación incluye obstáculos ambientales también para los gigantes: su capacidad de atravesarlos no permite nacer dentro de ellos.

Los terrestres normales usan la región de navegación habitual; los cuatro gigantes, la región independiente ya existente. Se comprueba su sincronización antes de generar; no se hornea navegación durante la partida. Las posiciones son globales y los cuerpos generados usan `top_level`, de modo que desplazar el nodo administrador no desplaza el ecosistema ni cambia los límites del terreno.

El llenado comienza al cargar y alcanza gradualmente el objetivo de 60 criaturas. Se crea como máximo una criatura por intervalo de 0.2 s; cada búsqueda tiene intentos y presupuesto temporal limitados. El mínimo teórico para 60 es unos doce segundos, más sincronización y reintentos. Un fallo mantiene la plaza pendiente para otro ciclo; no bloquea el juego ni reduce permanentemente el objetivo. El presupuesto de 1.5 ms limita la búsqueda; no constituye una garantía de tiempo total incluyendo carga e instanciación del modelo.

## Muerte, población y respawn

El registro cuenta vivas, congeladas y cadáveres. `murio` conserva su significado original y no libera una plaza. La salida definitiva mediante `tree_exited` retira exactamente un registro y programa una vacante con retraso de 2 s. Durante la espera no se crea el reemplazo. Después se realiza un sorteo nuevo; no tiene que repetirse la especie.

Las vacantes son independientes, por lo que muertes simultáneas no duplican reposiciones. Antes de crear se comprueba de nuevo el máximo. Congelar no crea vacantes. La eliminación externa de una instancia registrada también se recupera, sin atribuirle botín o una muerte que no ocurrió.

Al bajar `max_creatures` durante la sesión no se borran cuerpos vivos: se deja de reponer hasta que la población descienda al nuevo objetivo. Aumentarlo añade plazas. `enabled = false` detiene la generación y su reloj de espera; no borra criaturas ni detiene el administrador de actividad.

## Congelación y reactivación

El temporizador central comprueba distancia horizontal al jugador cada 0.5 s, usando distancia al cuadrado. Un ejemplar congelado se activa a 100 m o menos. Uno activo se congela al superar 110 m. Los cambios de altura no alteran el rango; en el tramo 100–110 m se conserva el estado previo. Si desaparece el jugador, se busca el nuevo miembro de `Jugador` en la comprobación central y se conservan congelados los vivos hasta disponer de referencia válida.

`Enemigo.establecer_actividad(false)` guarda los modos de procesamiento del subárbol y suspende todos los nodos, incluidos los configurados como ALWAYS. Deshabilita AnimationMixer, pausa AnimationPlayer y desactiva la evasión del NavigationAgent3D. Quedan suspendidos IA, percepción periódica, navegación, gravedad, movimiento, animaciones, oscilación de vuelo, temporizadores y ataques. Los animales pasivos se desconectan además de la señal global de ruido mientras están congelados.

Los CollisionObject3D usan temporalmente `DISABLE_MODE_KEEP_ACTIVE`: desactivar procesos no retira los cuerpos físicos ni sus formas. El jugador y las otras criaturas siguen chocando con ellos. No se modifican capas, máscaras ni excepciones de gigantes, no se usa `get_tree().paused` y las criaturas siguen siendo visibles.

Al reactivar se restauran los modos originales, animadores, temporizadores y evasión; los pasivos vuelven a escuchar ruido. Se conservan transformación, velocidad, vida, especie, objetivo y temporizadores de conducta. La IA vuelve a evaluar objetivos en el siguiente paso normal. Si había un ataque pendiente se cancela su impacto y se conserva una espera antes de otro ataque, evitando un golpe o disparo instantáneo acumulado. Los proyectiles que ya se habían lanzado continúan bajo su sistema existente, independiente del emisor.

Si un cuerpo congelado recibe daño mortal, la base restaura primero su procesamiento y después ejecuta la muerte habitual: animación, botín único y desaparición tras `duracion_cadaver`. El administrador no vuelve a congelar muertos. Alejarse no deja cadáveres permanentes ni revive criaturas.

## Parámetros del Inspector

Seleccionar `main/SpawnCriaturas`:

| Propiedad | Inicial |
| --- | --- |
| `max_creatures` | 60 |
| `small_spawn_weight` / `medium_spawn_weight` / `large_spawn_weight` | 50 / 30 / 20 |
| `respawn_delay` | 2 s después de desaparecer |
| `min_creature_distance` | 12 m, ampliada cuando lo exigen los radios físicos |
| `min_player_distance` | 40 m más radio físico |
| `max_slope_degrees` | 30° |
| `max_ground_variation` | 0.35 m bajo el apoyo |
| `max_spawn_attempts` | 32 por lote |
| `spawn_interval` / `retry_delay` | 0.2 / 0.5 s |
| `spawn_time_budget_ms` | 1.5 ms de búsqueda por lote |
| `distribution_cell_size` | 128 m |
| `random_seed` | 0: aleatoria; otro valor permite reproducir el sorteo |

La semilla facilita las pruebas del selector; el presupuesto temporal de búsqueda puede cambiar las posiciones y el orden efectivo entre máquinas o cargas de CPU diferentes.

Seleccionar su hijo `CreatureActivationManager` para editar `activation_distance = 100`, `deactivation_distance = 110` y `activation_check_interval = 0.5`. Si la distancia de desactivación es menor que la de activación se utiliza esta última como límite efectivo.

Para registrar una especie nueva: preparar su escena con la base de criatura existente, crear un recurso `EspecieCriatura` en su carpeta, asignar escena/ID/tamaño/escala y añadirlo a `SpawnCriaturas.species`. `spawn_enabled` permite retirarla del sorteo sin borrar la escena. Una nueva especie voladora puede sobrescribir `altura_generacion()` como Avispa. El algoritmo no depende del nombre de ninguna especie.

## Pruebas y límites

Archivos creados: `Mapa/CreatureSpawnManager.gd`, `Mapa/CreatureActivationManager.gd`, `Mapa/EspecieCriatura.gd`, `Mapa/SpawnCriaturas/SpawnCriaturas.tscn`, los 14 `spawn_<especie>.tres` de las carpetas de entidades, `tests/MundoPrueba.gd`, `tests/spawn_criaturas.gd` y los UID generados por Godot.

Archivos de juego modificados: `Mapa/main.tscn`, `Enemigos/Enemigo.gd`, `Animales/AnimalPasivo.gd`, `Enemigos/EnemigoDistancia.gd` y `Enemigos/Avispa/avispa.gd`.

Pruebas adaptadas al preparador: `sprint1.gd`, `vitales.gd`, `combate.gd`, `pistola.gd`, `enemigos.gd`, `criaturas.gd`, `criaturas_fisica.gd`, `criaturas_ampliadas.gd`, `sprint2_cierre.gd`, `sprint3_recorrido.gd` y `fase1_mapa.gd`, bajo `tests/`. Documentación actualizada: AGENTS.md, CRIATURAS.md, FLUJO-TRABAJO.md, manual_usuario.md, PROGRESO.md y pruebas.md, además de este documento.

`tests/spawn_criaturas.gd` carga main real, comprueba población, distribución, selección estadística, posiciones físicas, las 14 especies, conservación de estado, histéresis, temporizador central, callbacks de ruido, colisiones, muerte lejana, botín, reposición y recuperación tras búsquedas fallidas. Las regresiones anteriores usan `tests/MundoPrueba.gd`, que instancia las escenas originales en sus posiciones previas y retira el administrador únicamente dentro de ese encuentro de prueba. No se conservan actores de prueba en la partida real ni se alteran las expectativas originales de daño/inventario.

Los resultados finales y registros están en PROGRESO.md y pruebas.md. Se ejecuta con el Godot **4.7.2 Mono** disponible y Terrain3D 1.1.0; **4.6.1 no está validado**. No se realizó partida visual ni medición de FPS con renderizado para esta entrega. La sesión no se guarda en disco y no incorpora días, comercio o seguridad funcional del pueblo. Conviene revisar visualmente poses, apariciones en pendientes y equilibrio de población durante una partida prolongada.

## Optimización del 21 de noviembre

El registro aplica culling nativo de modelos a 180 m, conservando la actividad 100/110 m y cuerpos físicos. Las barras se dibujan hasta 45 m. La percepción y rutas reutilizadas se describen en PROGRESO.md. La espera de la prueba de población escala con spawn_interval; no se reduce su población exigida para aprobar. Las cifras 120 de ejecuciones anteriores conservan su fecha.
