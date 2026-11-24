# Criaturas — ampliación del 13 de noviembre de 2026

Actualización de rendimiento del 21 de noviembre: objetivo de **60 criaturas**, generación más repartida, percepción/rutas reutilizadas y culling visual sin retirar colisiones. Audio protegido contra administradores o voces musicales duplicados; AmbienteBosque continúa junto a una sola pista. Clips configurados aislados sin copiar todo el catálogo de animaciones. Resultados ejecutados y medición posterior en [PROGRESO.md](PROGRESO.md). Las cifras anteriores conservan su fecha.

Actualización del 21 de noviembre: seguridad funcional integrada en fase 2. `ZonaSegura` excluye apariciones con margen físico, descarta objetivos protegidos, corta persecución/ataques y evita daño por proyectiles pendientes. Se conservan población 120, activación por distancia, capas, formas y rutas. Detalles en [FASE2-ECONOMIA-AUDIO.md](FASE2-ECONOMIA-AUDIO.md). Los registros anteriores describen su fecha original.

Estado posterior, 14 de noviembre: main ya usa generación automática de 50 criaturas y activación por distancia; las cuatro instancias manuales se sustituyeron por el administrador. Todas las escenas siguientes forman parte del catálogo. Arquitectura, parámetros y alta de especies en [SPAWN-CRIATURAS.md](SPAWN-CRIATURAS.md). Las referencias siguientes a la colocación manual describen el cierre anterior de esta ampliación.

## Escenas configuradas

Se conservaron las diez escenas nuevas, sus UID, modelos, escalas y formas originales. Se añadieron scripts, propiedades de animación y NavigationAgent3D. Ocho escenas terrestres incorporan el pequeño apoyo `ColisionSuelo` usado por las criaturas anteriores: evita que el cuerpo visual se hunda hasta que las cápsulas del torso toquen el terreno. Zombie ya tiene su cápsula hasta los pies; Avispa conserva únicamente su colisión original.

| Categoría y carpeta | Nuevas criaturas | Conducta reutilizada |
| --- | --- | --- |
| `Animales/` | Alpaca, Vaca | `AnimalPasivo`: huida por ruido/daño, deambulación y comida. |
| `Dinosaurios/Herviboros/` | Brontosaurio, Estegosaurio, Parasaurio, Reno, Toro | `HerbivoroNeutral`: defensa tras daño, alerta de manada y abandono del atacante. Se respeta la categoría de sus carpetas. |
| `Dinosaurios/Carnivoros/` | Velociraptor | `Carnivoro`: jugador y presas vivas detectables, preferencia por la más cercana. |
| `Enemigos/` | Zombie, Avispa | Agresión de `Enemigo`; Zombie cuerpo a cuerpo y Avispa con `EnemigoDistancia`. |

Las escenas están listas para instanciarse. No se añadieron apariciones nuevas a main ni un sistema de encuentros: se conserva la distribución del propietario. Las pruebas instancian las diez dentro del mapa real.

## Reutilización y configuración

`Enemigo.gd` sigue gestionando vida, gravedad, navegación, percepción, movimiento, sincronización del impacto, muerte única, barras y botín. Se extrajeron sin cambiar sus decisiones las conductas del Triceratops y Rex a `HerbivoroNeutral.gd` y `Carnivoro.gd`, en sus respectivas carpetas de categoría. Los scripts originales conservan sus nombres y constantes de clips como adaptadores de modelo.

`EnemigoDistancia.gd` contiene el código de aproximación, alcance y creación del proyectil que antes vivía en `arana.gd`. Araña sigue alternando golpe cercano y proyectil con sus mismos valores. `solo_proyectiles` permite reutilizarlo en Avispa, incluso cuando el jugador está justo debajo. `ProyectilEnemigo.gd/.tscn` no cambian.

Los valores de vida, daño, velocidad y percepción de las nuevas criaturas proceden de la referencia de su categoría: venado, Triceratops, Rex o Araña. Son valores iniciales de configuración, no un nuevo balance por especie. Los alcances de contacto y las posiciones de las barras se ajustaron al tamaño de cada modelo. Las tablas existentes se reutilizan sin modificarlas: 2 recursos animales para pasivos, 6 para neutrales, 12 para el carnívoro y 1 oro para enemigos. Todas las propiedades siguen disponibles en el inspector.

## Clips asociados

La tabla usa el nombre completo `prefijo + clip`. Se inspeccionaron los GLB y se comprobaron los AnimationPlayer importados durante la ejecución.

| Criatura | Prefijo | Reposo | Caminar | Correr/huir | Ataque | Muerte | Comer |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Alpaca, Vaca | `AnimalArmature\|` | Idle | Walk | Gallop | Attack_Headbutt* | Death | Eating |
| Reno, Toro | `AnimalArmature\|` | Idle | Walk | Gallop | Attack_Headbutt | Death | — |
| Brontosaurio | `Armature\|Apatosaurus_` | Idle | Walk | Run | Attack | **Armature\|Stegosaurus_Death** (completo) | — |
| Estegosaurio | `Armature\|Stegosaurus_` | Idle | Walk | Run | Attack | Death | — |
| Parasaurio | `Armature\|Parasaurolophus_` | Idle | Walk | Run | Attack | Death | — |
| Velociraptor | `Armature\|Velociraptor_` | Idle | Walk | Run | Attack | Death | — |
| Zombie | `Armature\|` | Idle | Walk | **Walk** | Attack | Die | — |
| Avispa | `WaspArmature\|Wasp_` | Flying | Flying | Flying | Attack | Death | — |

*El clip de ataque de Alpaca/Vaca existe y queda asociado, pero la conducta pasiva no inicia ataques. No se añadió agresión a esos animales.*

Excepciones: Brontosaurio realmente incluye la muerte bajo el nombre de Stegosaurus; se enlaza ese clip sin renombrar el GLB. Zombie carece de Run erguido: se usa Walk, manteniendo la velocidad terrestre de la referencia. No se utiliza `Running_Crawl`, que corresponde a una postura distinta. Avispa usa exclusivamente sus tres clips reales; no se buscan Idle/Walk/Run en ese modelo.

`Enemigo._preparar_animaciones()` aplica la asociación exportada a todas las especies. Duplica las bibliotecas por instancia antes de configurar bucles: reposo, locomoción y comida se repiten; ataque y muerte terminan. `_reproducir_animacion()` conserva la protección contra reiniciar un clip cada fotograma. La duración del ataque y `fraccion_impacto_ataque` siguen determinando el instante de daño/disparo.

## Paso ambiental exclusivo de gigantes

`atraviesa_obstaculos_ambientales` solo está habilitada en Rex, Triceratops, Brontosaurio y Estegosaurio. Se puede cambiar desde el inspector o durante la sesión.

El generador mantiene sus capas, máscaras, agrupación y formas originales. Registra sus cuerpos RID en excepciones de colisión de cada gigante mediante PhysicsServer3D. No se incluyen los cuerpos de Terrain3D que sostienen el suelo, edificios, personajes u otras criaturas. Al desactivar la capacidad se retiran las excepciones. Al regenerar, el generador retira las de los RID anteriores y aplica las de los cuerpos nuevos. Funciona tanto si la criatura se añade antes del generador como después. No hay sondeo por fotograma ni desactivación global de colisiones.

La navegación normal sigue usando `Navegacion.res`. `NavegacionGigantes.res` contiene terreno y edificios, omitiendo exclusivamente las formas de instancias ambientales. Tiene 23,484 polígonos, celdas de 1/0.2 m, radio de agente 1 m, altura 2 m, pendiente máxima 45° y escalón 0.4 m. Conserva el componente conectado al pueblo. Esta resolución evitó los triángulos solapados producidos por el horneado inicial de 0.5 m sin vegetación.

`Mapa/NavegacionGigantes.gd`, conectado a la nueva región de main, crea un mapa de navegación independiente y libera su RID al salir. Evita fusionar dos mallas que cubren la misma superficie. Los cuatro agentes seleccionan ese mapa/capa 2; desactivar la capacidad restaura el mapa normal/capa 1. No se cambian sus reglas de selección de objetivos, daño, defensa o caza.

Tras editar relieve o edificios, ejecutar `tests/preparar_navegacion.gd`: ahora genera ambas mallas. Para regenerar solo la de gigantes sin tocar la normal, añadir `-- --gigantes`. No se hornea al arrancar. En una escena distinta de main que necesite rutas para gigantes debe instanciarse también la región configurada; la escena de criatura conserva su movimiento físico aunque no exista una malla navegable.

## Avispa

`avispa.gd` es la única especialización nueva por entidad. Sobrescribe el cálculo vertical de `Enemigo`, utilizando `Terrain3D.data.get_height(global_position)` para medir el suelo real sin confundir copas o rocas con su superficie. En escenas sin Terrain3D dispone de un rayo de respaldo, con máscara de suelo configurable y exclusión de cuerpos móviles.

La raíz intenta mantener 3 m sobre la superficie más una oscilación senoidal de amplitud 0.15 m y frecuencia 0.7 Hz. La velocidad vertical se suaviza exponencialmente y se limita a 6 m/s; no se teletransporta al cambiar de altura y conserva la última superficie válida cuando no hay suelo. `MOTION_MODE_FLOATING` evita el comportamiento de apoyo de una criatura terrestre. El avance horizontal usa la navegación y aceleración compartidas; `path_height_offset = -altura_vuelo` permite avanzar por rutas del suelo desde el aire.

Fly se usa mientras vive y no ataca. El estado ATACANDO protege Attack hasta su finalización; la muerte cancela el ataque y conserva Die por el mismo flujo de cadáver/botín. El vuelo vertical no escribe animaciones. Alcance 10 m, daño 15 y espera mínima de 1 s proceden del combate de Araña, ampliado como siempre si el clip de ataque dura más. El proyectil y su colisión son los existentes.

## Archivos

- Nuevos: `Dinosaurios/Herviboros/HerbivoroNeutral.gd`, `Dinosaurios/Carnivoros/Carnivoro.gd`, `Enemigos/EnemigoDistancia.gd`, `Enemigos/Avispa/avispa.gd`, `Mapa/NavegacionGigantes.gd`, `Estructuras/Mapa/NavegacionGigantes.res`, `tests/criaturas_ampliadas.gd` y sus UID generados por Godot.
- Modificados: las diez escenas de la primera tabla, `Rex.tscn`, `Triceratops.tscn`, sus dos adaptadores de scripts, `arana.gd`, `Enemigo.gd`, `AnimalPasivo.gd`, `Terrain3DInstanceColliders.gd`, `Mapa/main.tscn` y `tests/preparar_navegacion.gd`.
- Pruebas existentes: `terrain_colisiones.gd` aísla el suelo cuando oculta el cactus consultado; `criaturas_fisica.gd` restablece el encuentro defensivo en campo abierto después de la deambulación aleatoria para no colocar al objetivo dentro de la muralla. Se mantienen las expectativas de colisión y daño.
- Documentación: este archivo, AGENTS.md, COLISIONES-TERRAIN3D.md, PROGRESO.md y pruebas.md.

## Validación y límites

Resultados finales y registros en PROGRESO.md y pruebas.md. Las pruebas incluyen física real, clips, vida, muerte y botín de las diez escenas, barridos de los cuatro gigantes frente a formas originales de árbol/roca, bloqueo del jugador y venado, y vuelo/daño de Avispa. No equivalen a una partida visual.

El ejecutable disponible es Godot **4.7.2 Mono**, el mismo registrado por el proyecto; no se certifica ejecución en **4.6.1**. No se cambiaron los modelos originales, las regiones DataMap ni la malla normal de navegación. Quedan la revisión visual de poses/transiciones, alcance aparente y equilibrio en una partida, y la colocación de nuevas apariciones donde decida el propietario. No faltan clips obligatorios sin una alternativa documentada.
