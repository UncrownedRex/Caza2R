# Progreso de Caza2R

## Correcciones previas a la fase 5 · 23 de noviembre

El HUD comparte un aviso para pueblo y zonas de peligro. El sondeo del gestor compara la zona con la anterior. Cada entrada sustituye la etiqueta, espera tres segundos y desvanece su opacidad durante uno.

El caballo de Stand usa el componente Comerciante y un catálogo de solo oro. E abre la venta individual o de todas las barras por $50 cada una. El precio especial pertenece al catálogo. El granjero conserva su precio anterior de $40. Ambas operaciones pasan por ComercioJugador y sus señales de inventario, audio y jornada.

SistemaDias controla la luz direccional, el cielo procedural, el ambiente y la niebla del mapa. En el inspector, amanecer, luz_dia, atardecer y noche duran 60, 300, 60 y 300 segundos activos. El ciclo visual se repite y solo el descanso cierra la jornada y devuelve el reloj al amanecer. El campo opcional hora del estado v1 guarda segundos de ciclo. Las partidas anteriores comienzan al amanecer.

CreatureSpawnManager expone persistentes (50), temporales (10), max_creatures (60), radio_minimo_temporal (40 m), radio_maximo_temporal (90 m), distancia_retirada (120 m) e intervalo_revision (2 s). Las plazas se conservan hasta salir el cuerpo y esperan respawn_delay (2 s). Una posición inválida vuelve a intentarse bajo el presupuesto existente. El administrador de actividad mantiene activation_distance (100 m) y deactivation_distance (110 m). Los temporales involucrados en combate o persecución siguen procesando. Dormir conserva los encuentros persistentes. La población pertenece al mundo cargado.


## Fase 4 — cierre técnico del 22 de noviembre de 2026

Las tres ranuras, la recuperación desde respaldo y la pausa se verificaron en Godot 4.6.1 Mono. El lector trata los fallos de decodificación como una ranura dañada y conserva su sello para la recuperación. En la reapertura desde otro proceso se compararon las 23 casillas, el saldo, los vitales, el arma activa, las reservas y la jornada con la instantánea en disco.

Se reprodujo el aviso de salida de las dos pistas OGG en combate con FPS fijos. El cierre ahora espera al mezclador con tiempo real y la regresión de fase 3 utiliza la misma salida que el juego. La partida humana completa y la escucha del menú y la pausa siguen pendientes. [Resultados de pruebas](pruebas.md) · [Estado de fase 4](Fase4.md)

## Fase 3 — tres zonas, encuentros renovables y días — 21 de noviembre de 2026

Implementada sobre los sistemas existentes: un solo spawner de **60 cuerpos registrados**, activación **100/110 m**, tres recursos de zona con dificultad creciente, exclusión segura/huella física, vacantes y renovación gradual por día. Solo dormir en **Casa6** avanza el contador desde Día 1; el resumen registra bajas del jugador, recursos recogidos, ventas/compras confirmadas y dinero recuperado separado. No se reinicia el mapa ni se pierden inventario, saldo, armas, reservas, botín o mochilas. Cadáveres conservan 10 s exportables. Detalles, coordenadas, decisiones, lista completa de archivos y recorrido manual en [FASE3-ENCUENTROS-DIAS.md](FASE3-ENCUENTROS-DIAS.md).

Rifle: cargador **1**, reserva máxima/base **15**, recarga después de cada disparo y referencia del visor compartida con el raycast, X -0.00625 del viewport. AK: reserva **200** y descenso individual **0.01 m** en espacio de cámara. Reservas siguen empezando vacías; cajas/tiendas usan los nuevos máximos. Pistola/escopeta conservan 40/30 y sus datos. No se cambian modelos, escalas, cámara principal, daño, cadencia o sonidos.

Optimizaciones de esta fase: armas del suelo sin procesos de orientación/fuego, temporizadores de alcance de casa/comercio detenidos al ocultarse, contador diario por eventos, aviso de zona central cada 0.5 s y renovación sin escanear registros cuando no queda trabajo. Se conservan las optimizaciones anteriores de percepción, rutas, congelación, culling y audio sin atribuirlas a esta entrega. No se aplica pooling ni se elimina botín persistente sin una regla explícita.

### Pruebas ejecutadas

Godot **4.7.2 Mono**, Terrain3D 1.1.0 y Jolt. Últimas ejecuciones aprobadas:

| Batería | Resultado |
| --- | --- |
| Fase 3 sin ventana | **165/165** |
| Spawn/activación con 60 criaturas | **520/520** |
| Armas de fuego | **81/81** |
| Pistola | **52/52** |
| Inventario | **87/87** |
| Equipamiento sprint1 | **49/49** |
| Vitales | **43/43** |
| Combate | **41/41** |
| Economía, refugio, seguridad y audio fase2 | **135/135** |
| Optimización | **72/72** |
| Botín/munición/muerte sprint2 | **67/67** |
| Enemigos | **25/25** |
| Criaturas | **42/42** |
| Criaturas físicas | **27/27** |
| Criaturas ampliadas | **287/287** |
| Colisiones Terrain3D | **68/68** |
| Integración de mapa | **33/33** |
| Recorrido inventario/consumo/muerte | **28/28** |

**1822 comprobaciones sin fallos** en las baterías sin ventana. La integrada de fase 3 usa 12 criaturas para aislar dos días; el presupuesto real de 60 se prueba en la batería de spawn y en las mediciones. La prueba nueva incluye disparo real sobre criatura generada, atribución de bajas, recogida física, venta/compra, rechazo sin estadísticas, resumen Día 1 → Día 2 → Día 3, clics repetidos, renovación coalescida, conservación y recuperación de un ejemplar del cofre después de dos descansos, dinero recuperado separado, recolección de recurso propio sin duplicación y liberación de balas/proyectiles. Rayos/impactos del visor coinciden con blancos de 10 cm a 5, 30 y 120 m. Las rutas zonales usan las capas originales de navegación normal y de gigantes.

Editor: importación y carga final **sin errores ni advertencias**, registro `.godot/fase3-editor-final.log`. Main: **180 fotogramas sin errores**, `.godot/fase3-main.log`. `git diff --check` sin incidencias. SDK .NET instalado **10.0.101**; no hay `.csproj` ni `.sln` propio que compilar. Los C# del proveedor no se modificaron. No se certifica Godot 4.6.1.

Se adaptaron expectativas antiguas de reservas y rifle, incluido audio: disparar su única bala puede emitir inmediatamente la recarga automática; se cuenta un disparo confirmado en vez de exigir que sea el último sonido. Se corrigieron las preparaciones nuevas de pruebas: ruta real de Mochila.tscn, capa 2 de gigantes y restauración de la cámara tras el ensayo de puntería. No se retiraron comprobaciones de daño, colisiones o conservación para aprobar.


**Validación con ventana:** fase 3 **177/177**, con Forward Plus/D3D12 y capturas revisadas del resumen a **800×600, 1280×720 y 1920×1080**. Sumada a las baterías sin ventana: **1999 comprobaciones, 0 fallos**. Capturas definitivas del AK con desplazamiento de 1 cm revisadas en reposo, Run, disparo y recarga, y del visor con cargador 0/1. Son poses/simulaciones automatizadas; no acreditan una partida humana completa.

### Rendimiento medido

**Ryzen 7 5800X / RTX 3080**, Forward Plus/D3D12, **1280×720**, VSync desactivado en la medición, 60 criaturas. Tras calentamiento, 300 fotogramas por vista:

| Vista | FPS medios | p95 de fotograma | Activas |
| --- | --- | --- | --- |
| Pueblo | 217.5 | 6.238 ms | 3 |
| Acceso exterior | 193.1 | 6.901 ms | 3 |
| Centro | 315.3 | 4.396 ms | 1 |

Recorrido automático de cámara de 20 s: **192.1 FPS**, media **5.206 ms**, p95 **7.016 ms**, máximo **20.783 ms**, **0** fotogramas >50 ms. Llenado en **65.09 s**, con **2** picos >50 ms y máximo **459.63 ms**. Estado final: 60 vivas, 4 activas/56 inactivas, 3433 nodos, **0 huérfanos**, 0 balas/proyectiles pendientes y exactamente un Ambient y un Music. Memoria estática del motor **310.72 MiB**, sin representar toda la RAM/VRAM.

Comparación sin ventana: llenado **53.64 → 59.03 s**; recorrido medio **6.912 → 6.907 ms**, p95 **9.814 → 9.200 ms**, máximo **30.346 → 28.662 ms**; memoria estática **273.51 → 272.92 MiB**. No se atribuye un porcentaje de mejora: zonas, especies y ubicaciones varían con el presupuesto temporal; el llenado zonal tarda más en esta muestra. La comparación headless no mide FPS gráficos. Las cifras históricas de otro hardware no se usan como referencia equivalente.

Registros locales: `.godot/fase3-*.log`; `fase3-antes.json`, `fase3-despues.json`, `fase3-rendimiento.json`. Capturas en `.godot/fase3-resumen-*.png` y `arma-*.png`, sin versionar.

### Límites y pendientes

Implementación funcional comprobada en simulación; **aceptación manual de fase 3 pendiente**. Quedan una partida humana prolongada con múltiples combates en las tres zonas, escucha, comodidad, dificultad y pasos estrechos de gigantes. El recorrido de rendimiento es de cámara, con 1–4 criaturas activas, no una prueba de 60 IA luchando simultáneamente. No se afirma ausencia total de picos de carga. El guardado en disco y menú completo siguen en fase 4; la iluminación dinámica no se incorporó.

Los intentos iniciales del editor encontraron bloqueo de copia de la DLL/guardado de ajustes de Windows. La importación final pasó; la copia temporal versionada `addons/terrain_3d/bin/~libterrain.windows.debug.x86_64.dll`, inicialmente intacta, se restauró exactamente desde Git después del editor. Quedan dos temporales nuevos sin seguimiento, `~libterrain.windows.debug.x86_64.dll~RF452357.TMP` y `~RF456a14.TMP`: Windows negó eliminarlos incluso con ejecución autorizada. Los dos temporales que ya existían se conservaron. No hay cambios entregados en bibliotecas del complemento.

## Fluidez, audio exclusivo y 60 criaturas — 21 de noviembre de 2026

Por petición del propietario, la población objetivo baja de **120 a 60**. Se conservan especies, probabilidades, formas, botín, respawn a 2 s tras desaparecer y activación 100/110 m. La generación pasa a un lote cada 0.2 s con 1.5 ms de búsqueda; se reparte más el trabajo y el llenado puede tardar más. No se modifica el máximo de 120 cartuchos de asalto.

Optimizaciones aplicadas: percepción escalonada cada 0.12 s, conservando el delta acumulado; rutas reutilizadas para destinos fijos y actualizadas cada 0.25 s para desplazamientos del objetivo, con respuesta inmediata a cambios grandes; descarte de presas lejanas antes de rayos de visión y reutilización del mismo rayo dentro de un paso físico. Movimiento, gravedad, seguridad e impactos siguen comprobándose en física. Se aíslan las bibliotecas de animación con copia superficial y se duplican profundamente solo los clips configurados, manteniendo los datos originales y la independencia de cada criatura. El renderizador limita modelos gestionados a 180 m y barras a 45 m, sin cambiar cuerpos, máscaras ni las dos navegaciones. Se eliminan dos guardas duplicadas de ZonaSegura.

Audio reforzado: un solo administrador, polifonía explícita de una voz en cada reproductor, desvinculación de la pista anterior antes de la siguiente y prohibición de enviar música/ambiente a voces SFX. El jugador se registra al iniciar para conectar la limpieza inmediatamente, incluso en escenas de menos de 0.5 s. Se conserva AmbienteBosque simultáneo con una sola canción y fades sin crossfade de dos pistas. No se modifican archivos OGG ni se añade música de alerta activa.

| Prueba ejecutada | Resultado |
| --- | --- |
| `optimizacion` | **72/72** |
| `spawn_criaturas` | **520/520** |
| `fase2` | **135/135** |
| `enemigos` | **25/25** |
| `criaturas` | **42/42** |
| `criaturas_fisica` | **27/27** |
| `criaturas_ampliadas` | **287/287** |
| `sprint2_cierre` | **67/67** |
| `pistola` | **52/52** |
| `armas_fuego` | **79/79** |

Total de estas baterías: **1306 comprobaciones sin fallos**. La nueva prueba de optimización comprueba transiciones rápidas, rechazo de administrador duplicado, exclusividad de voces, 120 pasos sobre un destino fijo con una sola asignación, consultas de percepción reducidas, invalidación de visión al mover el objetivo, culling sin retirar colisiones e independencia de clips. La primera ejecución de spawn agotó su espera antigua con 55/60: el plazo ahora escala con el intervalo configurable (diez veces el mínimo teórico), manteniendo la exigencia de alcanzar exactamente 60 y las pruebas de muerte/reposición. La repetición pasó.

Medición posterior con renderizado, **NVIDIA GeForce GTX 1650**, **AMD Ryzen 5 5600H with Radeon Graphics**, **1280×720, Forward Plus/D3D12**, sin VSync/límite de FPS para medir. Población real 60. Muestreo de 300 fotogramas por vista después de calentamiento:

| Vista | FPS medios | Fotograma p95 |
| --- | --- | --- |
| Pueblo | 154.6 | 7.63 ms |
| Acceso exterior | 96.7 | 11.58 ms |
| Centro del mapa | 199.2 | 6.76 ms |

Recorrido automático de cámara de 20 s: **103.2 FPS medios**, p95 **12.05 ms**, máximo **23.30 ms**, **0 fotogramas por encima de 50 ms**. Es una prueba de cambios de visibilidad/activación, no una partida manual ni la validación de paso físico de esa cámara. Durante el llenado se registraron 2 picos superiores a 50 ms, máximo 804.26 ms; no se afirma haber eliminado todos los picos de carga. Llenado completo en 76.7 s en esta ejecución y semilla. El registro final encontró exactamente **un Ambient y un Music** activos.

No se publica un porcentaje de mejora: no terminó una medición anterior comparable. Los resultados posteriores describen este equipo y recorrido. Falta confirmar la sensación y el balance auditivo con el recorrido manual del propietario; las comprobaciones no garantizan el mismo FPS en todos los equipos o encuentros.

Archivos: `Sonidos/AudioMundo.gd`, `Enemigos/Enemigo.gd`, `BarraVidaCriatura.gd`, `Dinosaurios/Carnivoros/Carnivoro.gd`, `Mapa/CreatureSpawnManager.gd`, `CreatureActivationManager.gd`, `ZonaSegura.gd`, `Personajes/Player/player.gd`, `tests/spawn_criaturas.gd`; nuevos `tests/optimizacion.gd` y `tests/rendimiento.gd`. Datos de terreno, catálogo de instancias y modelos conservados. Registros `.godot/optimizacion-*.log`; medición `.godot/rendimiento-60-final.json` y `.log`. Godot 4.7.2 Mono; no se ha ejecutado 4.6.1.

## Fase 2 — pueblo funcional, economía y audio — 21 de noviembre de 2026

Implementados comercio con los Granjero/Traficante existentes, catálogos editables, compras/ventas atómicas, cantidades de venta, límites de peso/casillas y reservas, protección contra doble clic y reentrada, recuperación única de dinero físico y oro vendido expresamente. No hay inventario nuevo. La casa del cazador utiliza la entrada de Casa6 y fija la reaparición durante la sesión; dormir/días y guardado conservan sus fases posteriores.

El pueblo tiene una zona segura real que excluye spawn con margen, corta persecución y ataques y protege también de proyectiles ya lanzados. Mantiene capas, navegación, colisiones originales y excepciones de gigantes. El acceso de la casa se corrigió al quedar inicialmente dentro de su colisión.

`AudioMundo` es un autoload único: bosque permanente, bolsa aleatoria de cinco pistas exteriores, castillo en bucle y fades con un único reproductor musical. Buses Music/Ambient/SFX, pasos por distancia real en suelo y efectos por disparo/recarga aceptados. Por confirmación del propietario, compra, venta y recuperación de dinero utilizan **SonidoVenta.ogg**, una sola reproducción después del éxito. Al cambiar arma se detiene la voz de recarga, conservando su estado de juego. Al salir el jugador se detienen voces antes de liberar la escena; esto resuelve los avisos de reproducción OGG retenida del primer ensayo de inventario. Alerta preparada mediante API, sin conectarla a IA porque no hay un sistema musical de persecución definido para esta fase.

Validación ejecutada con **Godot 4.7.2 Mono, Jolt, Terrain3D 1.1.0**:

| Prueba | Último resultado |
| --- | --- |
| `fase2` | **135/135**; también con ventana, Forward Plus/D3D12 |
| Editor y main | Reapertura correcta y arranque de 600 fotogramas, sin errores |
| `git diff --check` | Correcto |
| `inventario` / `sprint1` / `vitales` | **87/87**, **49/49**, **43/43** |
| `combate` / `pistola` / `armas_fuego` | **41/41**, **52/52**, **79/79** |
| `sprint3_recorrido` / `sprint2_cierre` | **28/28**, **67/67** |
| `enemigos` / `criaturas` / `criaturas_fisica` | **25/25**, **42/42**, **27/27** |
| `criaturas_ampliadas` | **287/287** |
| `fase1_mapa` / `terrain_colisiones` | **33/33**, **68/68** |
| `spawn_criaturas` | **940/940**, población 120 en 16 regiones, 123 generaciones contando reposiciones |

Son **2,003 comprobaciones**, sumando la última ejecución de cada batería; la repetición con ventana de fase2 no se suma de nuevo. Las cuatro advertencias intencionales del generador de colisiones pertenecen a casos inválidos de prueba. La primera ejecución de criaturas mostró que Alpaca consultaba navegación antes de su sincronización completa: se añadió una espera acotada y una comprobación de preparación. El recorrido físico conserva salida desde el inicio y rodea las armas físicas preexistentes del 20 de noviembre, sin retirar colisiones ni cambiar terreno. Las restricciones del sandbox al cargar Terrain3D se resolvieron ejecutando con el acceso autorizado; no se cambiaron bibliotecas originales.

Capturas revisadas del comercio a **800×600, 1280×720 y 1920×1080**, suministros y casa, con D3D12/Forward Plus en AMD Radeon(TM) Graphics. El comercio usa fondo opaco tras detectar interferencia del HUD en la primera captura. Evidencia local: `.godot/fase2-visual-final.log`, `fase2-comercio-*.png`, `fase2-suministros.png`, `fase2-casa.png`, `fase2-headless-final.log`, `fase2-regresion-*.log`, `fase2-final-*.log`, `fase2-inventario-limpieza.log`. No son mediciones de rendimiento ni una partida manual.

**Pendiente de aceptación:** partida manual completa del ciclo, escucha/balance auditivo y equilibrio económico. **Godot 4.6.1 no se ha ejecutado y no se certifica**; se conserva la configuración 4.7 del proyecto. Descanso, días, guardado y beta exportada siguen pendientes según sus fases. Detalles técnicos, decisiones, archivos y pasos manuales en [FASE2-ECONOMIA-AUDIO.md](FASE2-ECONOMIA-AUDIO.md).

## Armas de fuego ampliadas — 20 de noviembre de 2026

Escopeta, AK-47 y Rifle incorporadas junto a los suministros del inicio, reutilizando `ArmaFuego` y las escenas, iconos, colisiones y áreas existentes. Nuevos recursos por arma: reserva correspondiente, cargadores de 6/30/5, peso 3.5/4/4.5 kg y recargas de 2.6/2.4/2.8 s. Escopeta dispara ocho perdigones por cartucho (12 de daño cada uno, dispersión 4 grados); AK-47 permite fuego automático cada 0.12 s (28 de daño); Rifle dispara de uno en uno (100 de daño, alcance 400 m). Son valores iniciales configurables en los `.tres`. No se ampliaron las reservas.

El rifle añade zoom al mantener clic derecho y visor circular con retícula graduada. El FOV pasa a 18 grados, la sensibilidad acompaña el zoom y se oculta la representación del arma. Soltar clic, abrir menú/inventario, cambiar o soltar arma, perder foco y morir restauran FOV, arma y cruz normal. El visor deja los controles habilitados para disparar y moverse. La recogida, HUD, recarga, cadencia y conservación del cargador usan el sistema compartido de la pistola.

Validación: **267 comprobaciones, 0 fallos** con Godot 4.7.2 Mono: `armas_fuego` **79/79**, `pistola` **52/52**, `inventario` **87/87**, `sprint1` **49/49**. Main arranca **180 fotogramas** sin errores. La prueba de pistola sustituye una espera de Timer por consulta del reloj monotónico: la cadencia del juego ya usa ese reloj. Se revisaron cuatro capturas a **1280 × 720, Forward Plus/D3D12**, incluida la mira; se corrigieron escala equipada y empuñadura de AK-47. No se realizó una partida manual completa ni una nueva medición de rendimiento. Fase 2 sigue pendiente.

Evidencia local: `.godot/armas-tests.log`, `.godot/armas-regresion-*.log`, `.godot/armas-main.log`, `.godot/armas-vista.log` y `.godot/arma-*.png`. Capturas reproducibles ejecutando `tests/armas_fuego.gd` con renderizado y `-- --capturas`.

## Población ampliada a 120 — 14 de noviembre de 2026

Validación headless: **940/940**, población inicial de **120** en las **16 regiones**, 123 generaciones contando las reposiciones. La selección de zonas pondera inversamente su ocupación para que una zona vacía pero difícil no excluya otras ubicaciones válidas. Se mantienen muerte, respawn y congelación. `git diff --check` correcto.

Por indicación del propietario, `CreatureSpawnManager.max_creatures` pasa de 50 a **120**. Las probabilidades, distancias de activación, congelación y respawn conservan su configuración. Manual, contexto y documentación técnica actualizados. `tests/spawn_criaturas.gd` utiliza un único objetivo de población y comprueba las plazas libres relativas a ese valor; el plazo de llenado escala con la población. La comprobación de apoyo usa la huella real para los modelos cuyas patas están desplazadas de su origen. Evidencia de esta validación: `.godot/spawn-120-pruebas.log`.

## Ecosistema automático y activación — 14 de noviembre de 2026

Main sustituye Araña, Venado, Triceratops y Rex manuales por `Mapa/SpawnCriaturas/SpawnCriaturas.tscn`. Objetivo 50, catálogo configurable de 14 especies, selección por tamaño 50/30/20 y elección uniforme de especie. Alturas/normales y regiones provienen de Terrain3D; navegación normal/especial, huellas y cada forma física original validan la colocación. La generación es gradual y acotada, con reintentos. Cada vacante conserva su sorteo durante las búsquedas fallidas para no favorecer a las especies fáciles de colocar.

`tree_exited` libera una plaza después del cadáver y programa reposición a 2 s; congelar no libera plazas. El administrador de actividad consulta X/Z cada 0.5 s, activa a 100 m y congela al superar 110 m. La base suspende procesos del subárbol, animaciones, temporizadores y evasión; conserva cuerpo físico, estado, vida, transformaciones, filtros y capacidades. Los pasivos dejan de escuchar ruido mientras están congelados. La muerte restaura el procesamiento del cadáver; reactivar cancela impactos pendientes sin reiniciar vida ni teletransportar.

Detalle, archivos y configuración: [SPAWN-CRIATURAS.md](SPAWN-CRIATURAS.md). No se alteraron modelos, escenas originales de especies, Terrain3D, regiones ni mallas de navegación. Se añadieron dos administradores, un tipo de recurso y 14 recursos por especie. Las regresiones usan `tests/MundoPrueba.gd` para conservar encuentros fijos sin retener criaturas manuales en la partida; la prueba nueva usa main real. Las esperas de encuentros físicos usan reloj de física y semilla fija, conservando duración, distancias y exigencias de daño.

Validación final: **Godot 4.7.2 Mono, Jolt, Terrain3D 1.1.0**, sin ventana:

| Prueba | Resultado |
| --- | --- |
| `spawn_criaturas` | **450/450**: 50 iniciales repartidas en 16 regiones, espacio físico y separación, posición válida para las 14 especies, selector de 30,000 muestras, congelación real, histéresis y temporizador central, ruido, vuelo, paso ambiental tras reactivación, muerte lejana, botín, dos muertes simultáneas y recuperación de búsquedas fallidas. 53 generaciones válidas contando reposiciones. |
| `criaturas_ampliadas` | **286/286** |
| `criaturas_fisica` | **27/27** |
| `criaturas` / `enemigos` | **42/42**, **25/25** |
| `sprint2_cierre` | **67/67** |
| `fase1_mapa` / `terrain_colisiones` | **33/33**, **68/68** |
| `sprint1` / `vitales` / `combate` | **49/49**, **43/43**, **41/41** |
| `pistola` / `inventario` / `sprint3_recorrido` | **52/52**, **87/87**, **28/28** |
| Reapertura del editor y main 1,200 fotogramas | Correctos; registros finales sin errores de scripts/carga. |
| `git diff --check` | Correcto. |

Son **1,298 comprobaciones** en esta entrega. Las cuatro advertencias deliberadas de entradas inválidas en la prueba del generador se mantienen como cobertura esperada. Las búsquedas rechazadas de spawn son normales y se reintentan: no son errores de Godot ni pérdida de plazas. La primera importación restringida no pudo copiar la DLL de Terrain3D ni guardar caché; la ejecución autorizada y la reapertura final funcionaron sin cambiar bibliotecas originales.

Evidencia local `.godot/spawn-pruebas.log`, `.godot/spawn-regresion-*.log`, `.godot/spawn-editor-final.log` y `.godot/spawn-main-final.log`. No se realizó revisión visual ni una medición de FPS con renderizado. Solo está disponible Godot **4.7.2**: **4.6.1 no se certifica**. Balance, partida prolongada, seguridad del pueblo y zonas de peligro quedan pendientes; el sistema no implementa guardado, comercio ni días.

## Ampliación de criaturas — 13 de noviembre de 2026

Configuradas las diez escenas nuevas, con sus modelos y colisiones conservados: Alpaca y Vaca pasivas; Brontosaurio, Estegosaurio, Parasaurio, Reno y Toro neutrales; Velociraptor carnívoro; Zombie y Avispa hostiles. No se añadieron apariciones al mapa. Conductas de Rex, Triceratops y Araña extraídas a bases compartidas, manteniendo sus adaptadores, valores y reglas. Inventario de archivos y clips reales en [CRIATURAS.md](CRIATURAS.md).

Los cuatro gigantes activan excepciones exclusivamente contra los cuerpos de instancias de Terrain3D. El generador las conserva al regenerar; jugador y criaturas normales mantienen sus colisiones. `NavegacionGigantes.res`, con 23,484 polígonos, omite vegetación y conserva terreno/edificios en un mapa independiente. Su resolución de 1 m elimina los avisos de triangulación de los primeros horneados de prueba. La herramienta offline ahora genera ambas mallas; en esta entrega solo se regeneró la nueva, mediante `-- --gigantes`.

Avispa reutiliza los proyectiles de Araña y mantiene 3 m sobre Terrain3D con oscilación y suavizado vertical. Flying/Attack/Death son sus únicos clips; el ataque usa el instante de impacto compartido. Brontosaurio enlaza su clip existente `Armature|Stegosaurus_Death`; Zombie usa Walk en ausencia de Run erguido. Las bibliotecas de animación se duplican por instancia antes de ajustar los bucles.

Validación automatizada con **Godot 4.7.2 Mono, Jolt y Terrain3D 1.1.0**:

| Prueba | Resultado |
| --- | --- |
| `tests/criaturas_ampliadas.gd` | **286/286**: las diez escenas, clips, bucles, comportamiento, vida, muerte única, botín, cadáver, barridos de gigantes contra árbol/roca, desactivación y regeneración, bloqueo de jugador/venado, vuelo en pendiente y proyectil de Avispa. |
| `tests/terrain_colisiones.gd` | **68/68**; se mantienen 5,828 formas y 911 cuerpos. La consulta del cactus excluye el suelo cuando este oculta la instancia en pendiente. |
| `tests/criaturas_fisica.gd` | **27/27**; defensa, huida y caza sobre relieve real. Los encuentros conservan distancias/esperas, eligiendo una presa visible y navegable y apartando otras presas para evitar selección de un objetivo diferente. |
| `tests/enemigos.gd` | **25/25**. |
| `tests/criaturas.gd` | **42/42**. |
| `tests/sprint2_cierre.gd` | **67/67**. |
| `tests/fase1_mapa.gd` | **33/33**. |
| Main sin ventana, 180 fotogramas | Salida 0, sin errores ni avisos de navegación. |

Registros locales `.godot/ampliacion-*.log`; horneado `.godot/criaturas-navegacion.log`; editor `.godot/criaturas-editor.log`. Las cuatro advertencias de casos inválidos provocados en la prueba del generador son esperadas. La primera importación restringida tuvo errores de caché/certificados y se repitió fuera del sandbox; no se cambiaron ajustes globales para ocultarlos.

No hubo partida ni revisión visual de esta ampliación. Solo se encontró el ejecutable **4.7.2**, por lo que no se certifica Godot **4.6.1**. Las apariciones nuevas y la revisión visual/equilibrio quedan a elección del propietario. Se conservaron los cambios previos, regiones, modelos y malla normal; las bases nuevas no implementan comercio ni encuentros renovables.

## Cierre de la fase 1 — 13 de noviembre de 2026

**Fase 1 completada mediante implementación, pruebas físicas automatizadas y revisión de capturas con renderizado. Lista para comenzar fase 2.** El propietario completó el relieve y retiró la caja plana de 1000 × 1000; se conservaron las regiones y la construcción visual del mapa.

- Navegación offline en `Estructuras/Mapa/Navegacion.res`, generada por `tests/preparar_navegacion.gd`: 61,474 polígonos transitables en el componente conectado al pueblo. Fuente: triángulos de Terrain3D, formas estáticas de edificios y todas las instancias físicas. Celdas 0.5/0.2 m, radio 1 m, altura 2 m, pendiente 45° y escalón 0.4 m. Se excluyen islas desconectadas como tejados. Regenerar después de cambiar relieve u obstáculos; no se hornea al arrancar.
- Búsqueda de IA ampliada a 65,536 polígonos: el límite predeterminado de 4,096 cortaba rutas largas antes del destino. Ataque decidido con distancia 3D y línea de visión; en pendientes continúa la aproximación si no podría acertar. Altura de visión configurable; Rex usa 8 m.
- Terrain3D usa **Full Game**, `collision_mode = 3`: suelo físico en todas las regiones, también lejos de la cámara. Evita caídas de criaturas, botín y cofres que estaban fuera del radio dinámico. Las colisiones de vegetación mantienen sus 5,828 formas en 911 cuerpos.
- Inicio y reaparición en `(-160, 0.05, 340)`, dentro del pueblo y mirando a suministros/salida. Bate, katana, pistola, pollo y cuatro cajas quedan a menos de 9 m. Criaturas iniciales ajustadas a sus alturas de terreno; Rex conserva daño base 55. Se eliminó la luz duplicada de main y se mantiene la del mapa.
- `tests/fase1_mapa.gd`: rutas de ida/regreso a accesos y distintos sectores, recorrido físico de una cápsula por la salida hacia el campo, apoyo de las cuatro criaturas, botín asentado en pendiente lejos de cámara, mochila recuperable, reaparición y vacío. **33/33**.
- `tests/terrain_colisiones.gd`: catálogo actualizado, cactus consultado físicamente y conservación de regeneración, filtros y liberación: **68/68**. `tests/criaturas_fisica.gd`: escenarios controlados sobre relieve real y comprobaciones de suelo relativas a Terrain3D, huida, defensa y caza: **27/27**. Ya no exige altura cero ni una carrera recta entre obstáculos arbitrarios.
- Regresiones: inventario **87/87**, recorrido de consumible/muerte **28/28**, sprint1 **49/49**, vitales **43/43**, combate **41/41**, pistola **52/52**, enemigos **25/25**, criaturas **42/42**, cierre sprint2 **67/67**. La expectativa de altura del cofre en sprint2 también usa el terreno real.
- Revisión visual: capturas de pueblo/acceso, bosque y transición a nieve/arena, con Forward Plus/D3D12 a 1152 × 720. Equipo: Ryzen 7 5800X y RTX 3080. Medición automatizada de tres vistas: medias **164–167 FPS**, fotograma p95 **15.1–15.3 ms**, monitor de física **10.5–15.5 ms**, memoria estática del motor aproximadamente **245.4–245.6 MiB**. No son memoria total del proceso ni una garantía para otros equipos.

Reapertura final del editor y arranque de main durante 180 fotogramas: correctos, sin errores ni avisos fuera del sandbox. Se regeneró la copia temporal de la DLL que usa Terrain3D en el editor después de un fallo de copia durante la primera comprobación; la biblioteca original no se modificó.

Evidencia local en `.godot/fase1-*.log`, `.godot/fase1-rendimiento.json` y `.godot/fase1-vista-0.png` a `fase1-vista-2.png`. No se sustituyó una partida humana larga por una afirmación de haberla realizado: el cierre usa recorridos físicos, pruebas de encuentros y revisión de imágenes. El equilibrio, la exportación y sesiones de 30–45 minutos siguen en las fases siguientes.

**Entrada a fase 2:** Granjero y Traficante ya están colocados junto a sus puestos, sin comercio ni diálogo. Implementar interacción con la API de interfaces del jugador, catálogos, compras/ventas atómicas y casa funcional. Reutilizar `Inventario`, `ItemData.precio`, saldo y las estructuras existentes. La seguridad funcional del pueblo pertenece a esa fase; la muralla por sí sola no la implementa.

## Registro previo al cierre — revisión del 13 de noviembre de 2026

Se revisaron configuración, escenas, scripts, catálogos, archivos incorporados y cambios locales. El commit `f74d6a9` del 11 de noviembre ya incorpora Terrain3D; el árbol actual añade más edificios, personajes, modelos y ajustes de terreno. Se conservó ese trabajo y esta revisión modifica únicamente documentación.

### Contenido observado

- **Terreno:** `Estructuras/Mapa/Mapa.tscn`, Terrain3D 1.1.0 habilitado, 16 regiones persistidas de tamaño 256 y spacing 1. Catálogo externo con 15 meshes y seis superficies (pasto, tierra, piedras, arena, roca y nieve), entorno y luz propios. La construcción visual está prácticamente terminada según el propietario; no se certifica aquí mediante una partida visual.
- **Pueblo:** 17 escenas físicas en `Estructuras/Edificios/`: Barracas, CampingStuff, Casa1, Casa2, Casa3, Fuente, Herreria, Mesa, MesaArmas, Muralla, ParedRepisa, Plaza, Pozo, Repisa2, Stand, tienda y TiendaCampaña. Main enlaza el mapa con siete instancias de Casa1, muralla, herrería, barracas, campamento y servicios decorativos. Casa2/Casa3 existen, pero los nodos Casa2–Casa7 del mapa reutilizan Casa1. La tienda cambió desde `Estructuras/Tienda/` a `Estructuras/Edificios/` y no tiene comercio.
- **Naturaleza:** 17 escenas reutilizables. Cactus tiene forma cilíndrica y ocupa el ID 3; PinoNevado tiene escena física, todavía sin entrada en el catálogo. También están disponibles árboles, palmera, plantas, rocas, tocones, césped y camino.
- **Personajes:** Granjero y Traficante son cuerpos estáticos con cápsula y área esférica, colocados junto al pueblo, sin lógica de diálogo o transacciones. Traficante usa el modelo Soldado.
- **Modelos incorporados:** Asalto, CarcasaArma, Francotirador, MSPD y Pistola2; numerosos edificios y mobiliario (incluidos Fogata, Mercado y TablaPicar); Cactus, PinoNevado y Soldado. Son recursos gráficos; no amplían por sí solos las armas jugables ni la economía. `Casa.glb` ya no está presente.
- **Colisiones:** generador con PhysicsServer3D, agrupación por celdas de 32 m, preservación de formas/filtros y regeneración sin duplicar. Las normales externas de Roca1/Nieve y sus mipmaps están enlazadas. Detalles en [COLISIONES-TERRAIN3D.md](COLISIONES-TERRAIN3D.md).
- **Complemento y ejemplos:** `addons/terrain_3d/` contiene la extensión nativa, plugin y wrappers C#; `demo/` contiene ejemplos, incluidos los de navegación. Esos ejemplos no están conectados como gestores de la partida.

### Medición y comprobaciones nuevas

Godot ejecutado: **4.7.2.stable.mono.official.ed1daf0bf**, ubicado en `C:/Users/prisp/OneDrive/Documentos/Godot_v4.7.2-stable_mono_win64/`. Física Jolt. Recuentos obtenidos cargando las regiones y el generador actual, no estimados desde el archivo de escena:

| Dato | Resultado actual |
| --- | --- |
| Instancias persistidas | 30,691 |
| Instancias con colisión del generador | 5,151, en ocho tipos |
| Instancias sin colisión del generador | 25,540 |
| Formas / cuerpos agrupados | 5,828 / 911 |
| Tipos físicos colocados | Arbol2 547; ArbolMuerto 643; Cactus 155; Roca1 461; Roca2 466; Roca3 216; Pino1 402; Tocon 2,261 |
| `tests/terrain_colisiones.gd` | **64/66**; ID 3 ya no es decorativo y hay ocho tipos físicos colocados, no siete |
| `tests/sprint3_recorrido.gd` | **28/28** sobre main actual |
| Main sin ventana, 180 fotogramas | Código de salida 0; repetido fuera del sandbox sin errores |

El generador no se modificó para acomodar los recuentos. Las 66 comprobaciones de colisiones incluyen conservación de regiones y regeneración; los dos fallos proceden de expectativas antiguas de contenido. La prueba todavía consulta físicamente los siete tipos originales, sin añadir una consulta específica del cactus. Las advertencias de casos inválidos deliberados son esperadas.

El arranque y las pruebas dentro del entorno restringido emitieron `Failed to read the root certificate store`. Al repetir main con acceso autorizado desapareció. No se atribuye ese mensaje al terreno. Registros locales: `.godot/revision-documentacion-terrain.log`, `.godot/revision-documentacion-recorrido.log`, `.godot/revision-documentacion-main.log` y `.godot/revision-documentacion-snapshot.log`.

No se repitió toda la batería histórica ni se hizo una partida con ventana, evaluación de FPS o exportación. Las cifras del 11 de noviembre y de octubre que siguen conservan sus fechas.

### Trabajo pendiente que cambia con el mapa

1. Main aún tiene caja plana de 1000 × 1000 y navegación plana de cuatro vértices en y = 0; hay que revisar su convivencia con el relieve y construir rutas para IA sobre terreno y obstáculos. Los fallos históricos entre jaulas no describen por sí solos el mapa actual.
2. Player comienza aproximadamente en `(25.75, 0, 9.36)`, lejos del pueblo alrededor de `(-161, 0, 355)`; equipo y cajas de prueba quedan cerca del origen. La reaparición guarda ese inicio, no una casa funcional. Rex está inicialmente a y ≈ 24.91 con daño sobrescrito a 99; revisar su intención y apoyo en suelo.
3. Revisar accesos del pueblo, pendientes, colisiones visuales, caída al vacío y colocación de botín/cofres. Main y la escena del mapa tienen una luz direccional cada uno. Seguridad del pueblo, distribución por peligro y rendimiento aún no están validados.
4. Ajustar expectativas de colisiones y revisar las pruebas físicas antiguas que exigen caminar a altura cero. Conservar verificaciones de comportamiento.
5. Implementar comercio sobre los personajes y estructuras existentes; después encuentros/días, menú/guardado y cierre de beta. El calendario original deja de representar el avance real; el plan actualizado usa entregas en [FLUJO-TRABAJO.md](FLUJO-TRABAJO.md).

## Registro del 5 de noviembre de 2026

## Sprint 3 — consumible y recorrido en el mapa

`PiernaPollo` usa las bases reutilizables `ConsumibleData` y `Consumible`, con datos e icono propios. Aparece junto al punto inicial del mapa. Se recoge con E, ocupa una casilla, pesa 0.5 kg y puede equiparse, soltarse y recuperarse. Mantener clic izquierdo durante un segundo gasta una unidad y cura hasta 25 puntos, limitado por la vida máxima. Soltar antes de tiempo cancela el uso; con vida llena no se gasta.

El modelo y su colisión se redujeron al 30 % (aproximadamente 30 cm); el ajuste de mano compensa la escala del esqueleto y conserva el tamaño del mundo al equiparse. Una barra pequeña bajo la mira muestra el progreso de consumo y desaparece al completar o interrumpir el uso.

`tests/sprint3_recorrido.gd` ejecutó **28 comprobaciones, 0 fallos** sobre `Mapa/main.tscn`: tamaño consistente al equipar, barra de consumo, recogida, lanzamiento y nueva recogida, cancelación y consumo, vida máxima, carga de 25 kg, muerte y recuperación de las 23 pertenencias desde la mochila. `tests/inventario.gd` conserva **87 comprobaciones, 0 fallos**.

La partida manual con ventana sigue pendiente. La simulación real del mapa no evalúa la legibilidad visual de interfaces ni la dispersión del botín entre obstáculos; esos dos puntos requieren observación durante una partida. Las veinte unidades de carne del recorrido se añadieron mediante la API del inventario para probar carga y recuperación, no mediante veinte recogidas manuales.

## Sprint 3 — inventario y recuperación de pertenencias

Estado: **alcance de inventario implementado y verificado mediante pruebas automatizadas, con y sin ventana**. La economía del Sprint 3 no está terminada. Falta una partida manual completa de recolección, carga, muerte y recuperación en el mapa.

La instrucción adicional del propietario reemplaza el lanzamiento individual de armas al morir: la mochila del suelo funciona como cofre y conserva las **23 posiciones completas**, incluidos huecos, armas, recursos y oro. E la abre y cada clic en su contenido recupera una unidad, respetando la capacidad del jugador. El dinero perdido sigue usando el cálculo y objeto físico previos; las reservas de munición permanecen en el jugador.

| Objetivo | Estado | Evidencia o límite |
| --- | --- | --- |
| 20 casillas de mochila y 3 de barra rápida, sin pilas | Implementado y verificado | Un único `Inventario`; la prueba comprueba 23 unidades, rechazo por falta de espacio y vistas de lectura. |
| I para abrir/cerrar, Escape y restauración de controles | Implementado y verificado | Prueba sin ventana y con ventana; cursor capturado al cerrar. `ui_inventario` era una acción de entrada, no existía una escena previa de cuadrícula. |
| Iconos, casillas vacías y movimientos entre secciones | Implementado y verificado | Clic en origen/destino mueve o intercambia; las armas se guardan/equipan sin duplicarse. Captura de las cuadrículas revisada a 1152 × 720. |
| Capacidad de 30 kg y pesos por datos | Implementado y verificado | Carne 1, huesos 0.5, piel 0.5, oro 1, Bat 2, Katana 2.5 y Pistola 1 kg. Peso negativo se convierte en cero. Munición sin casillas ni peso. |
| HUD amarillo y peso como fuente única | Implementado y verificado | `Inventario.peso_total` y señal `peso_cambiado`; admite decimales, muestra causa de penalización. |
| Movimiento normal, penalización y carga máxima | Implementado y verificado | Factor 1 hasta 24 kg; reducción lineal hasta 0 a 30. Caminar/correr mantienen diferencia; sin salto o consumo de carrera estando inmóvil; cámara y gravedad siguen funcionando. |
| Recogida de carne, piel, huesos y oro | Implementado y verificado | Rayo desde cámara, 2 m, mira, primer cuerpo y paredes; E y mensaje contextual. Un fallo de espacio/peso conserva el cuerpo. No hay recogida automática ni doble recogida. |
| Q sobre una casilla propia | Implementado y verificado | Prueba con cursor real; una instancia física por unidad, peso actualizado y casilla vacía sin efecto. Q en juego sigue soltando el arma activa. |
| Armas guardadas y cargadores individuales | Implementado y verificado | Guardar en mochila, tirar durante recarga, recoger y terminar la recarga conserva cartuchos, plazo y reserva. Las escenas y armas existentes se reutilizan. |
| Mochila de muerte como cofre de 23 posiciones | Implementado y verificado | Conserva orden, huecos y ejemplares; recuperación rechazada por espacio/peso conserva el objeto en el cofre. Repetir la muerte o un clic no duplica. |
| Muerte con inventario abierto y caída al vacío | Implementado y verificado | Cierra la interfaz, vacía peso y usa el último suelo pisado para colocar la mochila. |
| Dispersión física de recursos | Implementado y verificado en suelo plano | Impulso limitado solo para recursos; fricción, amortiguación y gravedad reales. Doce cuerpos permanecen a aproximadamente 4 m del origen tras asentarse. Pendientes, choques externos y obstáculos requieren revisión en partida. |
| Comercio, pilas y guardado | Pendiente | Los cofres permanecen durante la sesión; no hay persistencia en disco ni eliminación automática al vaciarlos. La curación con PiernaPollo se incorporó el 5 de noviembre. |

## Arquitectura y ampliación

- `ItemData` conserva identidad, categoría, icono, escena y peso común. Sus datos se duplican por unidad al recoger. El peso no acepta negativos ni valores no finitos. `admite_barra_rapida()` permite que nuevas categorías utilizables sean compatibles sin condicionales por nombre en Player.
- `Inventario` conserva `_items`; índices 0–2 de barra y 3–22 de mochila. `agregar_item`, `quitar_item`, `mover_item` y `transferir_item` son la API de modificación. `items` y `barra_herramientas` son vistas para lectura. `validar_insercion` distingue falta de espacio, peso e incompatibilidad. `peso_total` se calcula a partir de esos mismos ejemplares.
- Las armas priorizan la barra y después la mochila. Los recursos usan solo la mochila. `mover_item` intercambia referencias; `transferir_item` valida el destino antes de retirar el origen. La mano es una representación de la unidad activa, no otra pertenencia.
- `RecursoMundo` sigue siendo `RigidBody3D`. `CatalogoRecursos.datos()` carga los cuatro `.tres` que enlazan las escenas originales y sus iconos. `GeneradorObjetos` conserva la generación compartida y solo limita la dispersión de recursos.
- `InteraccionRecursos` concentra el rayo y el mensaje contextual. Player procesa E antes de la interacción por proximidad cuando hay un recurso/cofre apuntado, incluso si falta capacidad; una pulsación no intenta recoger otra cosa después de fallar.
- `ui_inventario` presenta los datos y pide las operaciones a los componentes. Usa la API de interfaces existente; muestra avisos de rechazo dentro del panel. `hud_jugador` recibe peso por señal. El controlador solo aplica el factor de velocidad, representa el arma y genera el cuerpo al soltar.
- `MochilaMuerte` tiene otra instancia del mismo componente `Inventario` para pertenencias que ya no posee el jugador. La muerte transfiere los ejemplares y sus posiciones; la recuperación valida cercanía, línea de visión, espacio y peso. Cierra la interfaz si el cofre desaparece o queda fuera de alcance. Se intenta recuperar la casilla original y después otra compatible.
- Preparado para objetos futuros mediante `ItemData` y escenas, para otros contenedores con `Inventario`, y para guardado mediante IDs y estado por ejemplar. `precio` y `maximo_pila` siguen disponibles para ampliaciones futuras; no implementan comercio ni apilamiento todavía.

## Archivos de esta implementación

**Creados:**

- `Personajes/Player/ui_inventario.gd` y `ui_inventario.tscn`: panel del jugador y cofre.
- `Personajes/Player/InteraccionRecursos.gd`: detección y recogida por mira.
- `Objetos/Recursos/item_carne.tres`, `item_hueso.tres`, `item_piel.tres`, `item_oro.tres`: datos configurables.
- `Objetos/Recursos/Carne_Icono.svg`, `Hueso_Icono.svg`, `Piel_Icono.svg`, `Oro_Icono.svg`: iconos de recursos.
- `tests/inventario.gd`: pruebas nuevas; Godot generó los `.gd.uid` y `.svg.import` correspondientes.

**Modificados:**

- `Personajes/Inventario.gd`, `Objetos/ItemData.gd`: capacidad, peso, datos por unidad y operaciones compartidas.
- `Personajes/Player/player.gd`, `player.tscn`, `hud_jugador.gd`: controles, UI, peso, movimiento, lanzamiento y muerte.
- `Objetos/Recursos/RecursoMundo.gd`, `CatalogoRecursos.gd`, `Objetos/GeneradorObjetos.gd`: recogida, catálogo de datos y dispersión física.
- `Objetos/Mochila/MochilaMuerte.gd`, `Mochila.tscn`: cofre recuperable con el inventario original.
- `Objetos/Katana/item_katana.tres`: peso actualizado de 1.5 a 2.5 kg. Bat y Pistola ya tenían los pesos requeridos.
- `tests/sprint1.gd`, `tests/combate.gd`: comprobaciones adaptadas a datos propios por ejemplar y a la API del inventario. `tests/sprint2_cierre.gd`: expectativas de muerte actualizadas a las armas dentro del cofre.
- `AGENTS.md`, `PROGRESO.md`, `FLUJO-TRABAJO.md`: contexto, resultados y objetivos del sprint.

Se conservaron los cambios previos del propietario en el mapa, tablas de botín, bala, acción de entrada, carpetas de futuras armas y eliminación de temporales del jugador. No se añadieron armas ni se cambiaron las reservas, los disparos o los números de daño.

## Validación del 16 de octubre

Godot **4.7.2**, ejecutable `C:/Program Files/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe`.

| Prueba | Resultado |
| --- | --- |
| `tests/inventario.gd` sin ventana | **87/87** |
| `tests/inventario.gd` con ventana, OpenGL Compatibility | **89/89**, incluye captura del ratón, cámara y Q bajo el cursor real |
| `tests/sprint1.gd` | **49/49** |
| `tests/vitales.gd` | **43/43** |
| `tests/combate.gd` | **41/41** |
| `tests/pistola.gd` | **49/49** |
| `tests/enemigos.gd` | **25/25** |
| `tests/criaturas.gd` | **42/42** |
| `tests/sprint2_cierre.gd` | **67/67** |
| `tests/criaturas_fisica.gd` | **23/27**; conserva los cuatro fallos previos de persecución entre jaulas |
| Importación/reapertura del editor sin ventana | Correcta tras regenerar el índice local de recursos |
| Mapa durante 600 fotogramas | Correcto; ejecución final sin errores ni avisos |
| `git diff --check` | Sin errores de formato |

La primera importación dentro del entorno restringido no pudo leer varios archivos existentes. Se repitió con acceso autorizado, se retiraron sus temporales y se regeneraron los índices locales de Godot; el arranque final y la prueba con ventana ya no muestran aquellos avisos de UID. No se modificaron UID de recursos existentes.

Ejecución nueva sin ventana:

```powershell
& 'C:/Program Files/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe' --headless --path . --script res://tests/inventario.gd --log-file .godot/sprint3-inventario.log
```

Para comprobar el ratón real, usar el mismo comando sin `--headless`, añadiendo `--rendering-method gl_compatibility --rendering-driver opengl3 --resolution 1152x720`. Esa prueba mueve el cursor, abre/cierra el inventario y termina sola. La captura revisada queda en `.godot/sprint3-mochila.png`; las bitácoras son locales y no se versionan.

## Revisión manual pendiente

1. Jugar en el mapa real: matar criaturas, apuntar al botín en el suelo, recogerlo, guardar armas y soltarlas con Q. Comprobar legibilidad, facilidad de apuntar y comportamiento entre obstáculos.
2. Llenar la carga, comprobar la sensación de caminar/correr y liberar peso. El HUD y los controles ya tienen verificación automatizada; el equilibrio de juego requiere una partida.
3. Morir con pertenencias repartidas, volver al cofre, abrirlo con E y recuperar parcial o totalmente. Revisar la colocación visual de la mochila entre estructuras y junto a otras pertenencias físicas.
4. Revisar la interfaz a otras resoluciones/escalas y con el renderizado habitual del proyecto. La revisión gráfica automatizada usó 1152 × 720 y OpenGL Compatibility.
5. Resolver en una tarea de navegación las cuatro persecuciones que chocan con las jaulas: Triceratops → jugador, Rex → venado, Rex → Triceratops y respuesta defensiva del Triceratops.

---

## Registro histórico — cierre del 15 de octubre de 2026

Las secciones siguientes conservan el estado anterior al inventario del Sprint 3. Las referencias a una mochila vacía, armas sueltas al morir y recogida pendiente fueron reemplazadas por la implementación descrita arriba.

## Sprint 2

Estado: **implementación principal terminada; integración de navegación en las jaulas pendiente**. Esta distinción procede de pruebas sin interfaz, no de una partida visual completa.

| Objetivo | Estado | Evidencia o límite |
| --- | --- | --- |
| Enemigo base, vida, percepción, regreso al origen y navegación general | Completado y verificado | `tests/enemigos.gd` (25) y `tests/criaturas.gd` (42). |
| Araña, venado, Triceratops y Rex con colisiones y distancias propias | Implementado, pendiente de validación | Cargan y actúan; faltan revisión visual y navegación de puertas de jaula. |
| Ataques cuerpo a cuerpo | Completado y verificado | `tests/combate.gd` (41), `tests/enemigos.gd` y `tests/criaturas.gd`. |
| Proyectil enemigo | Completado y verificado | La araña conserva ataque cercano y dispara a distancia; `tests/sprint2_cierre.gd` comprueba instante de ataque, impacto y daño. Aspecto visual pendiente de partida. |
| Pistola, números de daño, munición limitada y HUD | Completado y verificado | `tests/pistola.gd` (49) y `tests/sprint2_cierre.gd` (66). El aviso de daño junto a la mira no se modificó en este cierre. |
| Botín por criatura, impulso, muerte única y cadáver de 10 segundos | Completado y verificado | Una barra de oro para araña; 2, 6 y 12 unidades animales; recursos separados y persistentes. `tests/sprint2_cierre.gd`. |
| Cajas ilimitadas de las cuatro reservas | Completado y verificado | Interacción E, límites 10/120/30/40 y categorías separadas en `tests/sprint2_cierre.gd`. |
| Armas, dinero y mochila al morir el jugador | Completado y verificado | Tres armas conservan su estado, dinero con importe exacto y mochila persistente en `tests/sprint2_cierre.gd`. La mochila todavía no contiene recursos porque aún no se pueden recoger. |
| Señales básicas de daño y muerte | Completado y verificado | Barras de vida, número de daño del jugador, animaciones de muerte y mensajes. No se añadió sonido. |
| Persecución y caza desde las jaulas del mapa | Pendiente o incompleto | `tests/criaturas_fisica.gd`: 4 fallos de 27. La malla de navegación plana no incorpora las paredes ni la puerta; Triceratops y Rex persiguen objetivos exteriores contra la colisión del recinto. |

## Arquitectura incorporada

- `CatalogoRecursos` identifica escenas de carne, hueso, piel, oro y dinero. `RecursoMundo` almacena tipo y cantidad; no ofrece recogida.
- Cada criatura tiene un `TablaBotin` con `BotinOpcion` y pesos editables. `Enemigo._morir()` llama una sola vez a `GeneradorObjetos`, que también sirve para armas y dinero soltados por el jugador. El botín se añade a la escena del mapa, fuera del cadáver.
- `MunicionJugador` almacena reservas por categoría. `ArmaFuegoData` conserva en cada ejemplar el cargador y la recarga pendiente. La recarga aparta munición al iniciarse y concluye aunque el arma esté guardada o tirada.
- `MochilaMuerte` reutiliza la escena y modelo ya presentes. Su `contenido_recursos` es un diccionario estructurado vacío preparado para un inventario de recursos futuro. Una muerte en el vacío usa el último punto de suelo para dejar los objetos accesibles.

## Validación realizada

Godot 4.7.2 sin ventana: `sprint1` 48/48, `vitales` 43/43, `combate` 41/41, `pistola` 49/49, `enemigos` 25/25, `criaturas` 42/42 y `sprint2_cierre` 66/66. `criaturas_fisica` terminó con 23/27; sus cuatro fallos están en la tabla anterior. El mapa arrancó 600 fotogramas sin errores de carga. Las pruebas cubren lógica y físicas; queda comprobar en una partida la legibilidad y posición de cajas, botín, mochila y proyectil.

## Preparación del Sprint 3

Las escenas físicas y los tipos de recurso ya están identificados. La futura mochila funcional podrá almacenar cantidades por tipo en `contenido_recursos`; su apertura, transferencia y desaparición al vaciarse todavía no existen. La recogida de recursos, las pilas, el peso, el comercio y la recuperación de la mochila quedan para el siguiente sprint. Antes de ampliar las zonas de caza, la navegación de los recintos necesita una ruta real por las puertas o un ajuste deliberado de los puntos de aparición.
