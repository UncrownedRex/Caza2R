# Reporte de pruebas básicas de beta test — Caza2R

## Fase 5 · 3 de diciembre de 2026

El propietario dio por aprobada la aceptación humana para la versión 1.0.

La versión 1.0 se exportó con Godot 4.7.2 .NET para Windows x64. El ejecutable extraído del ZIP arrancó fuera del editor, con y sin ventana. El arranque gráfico usó D3D12 y Forward Plus en la GTX 1650. El ZIP incluye los datos del juego, el runtime .NET y la biblioteca de Terrain3D.

Se probó la copia de trabajo con Godot 4.7.2 Mono en Windows. Comercio y seguridad 136/136, encuentros y jornadas 165/165, menú 60/60, guardado y pausa 108/108, reapertura en otro proceso 38/38, mapa 33/33, vitales 43/43, combate 41/41 y spawn/activación 699/699. La prueba de guardado compara la stamina restaurada con la capturada antes de guardar y comprueba que el aviso del primer objetivo aparece al crear partida. La prueba de comercio pasó a comprobar la exclusión del pueblo tanto para criaturas persistentes como temporales. Los diagnósticos de decodificación en las pruebas negativas de guardado corresponden a archivos corruptos creados para ese fin.

Se inyectó la tecla E desde ambos lados del puesto. El catálogo del caballo abrió a 1.8 y 2.4 m, y el del granjero abrió a 1.8 m de cada lado. Se revisaron capturas de amanecer, día, atardecer y noche en la salida del pueblo y en las otras dos zonas. El HUD, los avisos y las siluetas del terreno se distinguían de noche en los puntos muestreados. Son posiciones de cámara controladas.

En Ryzen 5 5600H y GTX 1650, D3D12/Forward Plus a 1280 × 720, la medición de 20 s registró p95 de 16.0 ms y dos fotogramas por encima de 50 ms. La población estacionaria alcanzó 60 en 110.3 s. Otro recorrido de cámara de 72 s cubrió las tres zonas con el generador activo. Registró p95 de 23.8 ms, tres fotogramas por encima de 50 ms y un máximo de 852.3 ms en la muestra. De las 26 apariciones temporales registradas, ninguna quedó dentro del encuadre sin que la tapara el terreno. El recorrido incluyó arranque de la simulación y cambios visuales. Las cifras corresponden a este equipo y trayecto.

Evidencia local en `.godot/beta-*.log`, `.godot/beta-rendimiento.json` y `.godot/beta-vista-*.png`. La aprobación del propietario se registra por separado de estas ejecuciones automatizadas.

## Previas a la fase 5 · 23 de noviembre

Con Godot 4.7.2 Mono sin ventana, previas_fase5.gd verificó pausa, vuelta del reloj al amanecer al sumar 720 segundos, menor energía nocturna, venta de tres barras en dos operaciones, rechazo del reenvío y opacidad de la notificación tras sustituirla. Cero fallos. La prueba del ciclo adelanta el tiempo de simulación.

spawn_criaturas.gd obtuvo 622 comprobaciones sin fallos, 60 criaturas iniciales en 15 regiones y 73 generaciones válidas durante el recorrido. Se verificó la conservación de los 50 identificadores persistentes y la sustitución de temporales tras cambiar de posición. Las búsquedas de ubicaciones fallidas se posponen.

Regresiones ejecutadas: fase2 135/135, fase3 165/165, fase4 106/106, combate 41/41, inventario 87/87 y sprint2_cierre 68/68. La solución .NET compiló sin errores ni advertencias. La suite de guardado incluye lecturas deliberadas de archivos dañados.

Pendientes de evaluación humana: recorrido visual al anochecer, legibilidad y alcance de sombras, apariciones con cámara en movimiento y rendimiento gráfico. Véase FLUJO-TRABAJO.md.


## Fase 4 — validación del 22 de noviembre de 2026

Godot 4.6.1 Mono en Windows. La compilación de `Caza2R.sln` terminó con cero errores y advertencias. Las pruebas utilizaron series independientes en `user://pruebas-fase4/`.

| Prueba | Resultado | Evidencia |
| --- | --- | --- |
| Integración de fase 4 | 105/105 | Tres ranuras, pausa, recarga, corrupción con huella correcta y recuperación desde respaldo. |
| Reapertura en otro proceso | 38/38 | Día 2, saldo, vida, stamina, reservas, jornada y las 23 posiciones con el estado del arma. |
| Menú con ventana D3D12 | 74/74 | Capturas a 720p, 1080p y 1440p, pausa en el pueblo y salida desde el menú con código 0. |
| Combate con FPS fijos | 41/41 | Antes de la corrección quedaban AmbienteBosque y MusicaCastillo en uso. La misma ejecución con el reloj corregido terminó sin ese aviso. |
| Fase 3 a ritmo normal | 165/165 | Encuentros, combate, comercio y descanso con cierre por el servicio de sesión. |

El diccionario truncado con SHA-256 recalculado provoca diagnósticos nativos de `decode_variant` durante la prueba negativa. El juego rechaza la carga y conserva el respaldo. En una ejecución de integración apareció un aviso de ObjectDB al salir. La repetición con `--verbose` pasó las 105 comprobaciones sin reproducirlo. Su causa queda sin identificar.

Una ejecución exploratoria de fase 3 con `--fixed-fps 60` produjo 22 fallos de navegación, comercio y resumen. La ejecución normal pasó las 165 comprobaciones. Para reproducir el problema de audio con tiempo acelerado se usó `--fixed-fps 60` con `tests/combate.gd`.

Registros en `.godot/fase4-evidencia/aceptacion-*.log`. Se revisaron el inicio y la pausa a 1280 × 720 y las tarjetas de las tres ranuras a 2560 × 1440. Quedan pendientes la escucha de las transiciones y la partida humana completa. [Procedimiento de reproducción](FASE4-MENU-GUARDADO.md)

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

## Fase 2 — 21 de noviembre de 2026

**Implementación integrada; aceptación manual pendiente.** Nueva batería `tests/fase2.gd`: **135/135**, ejecutada sobre main con spawn suspendido para el encuentro controlado y también con ventana a través de D3D12/Forward Plus. Cubre ambos NPC y E, exclusión/cierre de interfaces, compras, ventas por cantidad, saldo/precio/casillas/peso, paquetes de reserva completos, doble clic, solicitud repetida y reentrada desde señales; observa estado confirmado en las señales. Incluye suministro comprado/curación, casa/reaparición, seguridad para hostiles/carnívoros/neutrales, proyectil real, exclusión de spawn, muerte, reservas, cofre, cargador y dinero físico recuperado una vez. Prueba bosque/castillo/exteriores, bolsas sin repetición, final de pista, cada disparo/recarga real, bloqueo por cadencia, pasos en suelo/aire/quietud, confirmación comercial y cambio de escena sin duplicar el administrador.

Regresiones de esta entrega: inventario **87/87**, sprint1 **49/49**, vitales **43/43**, combate **41/41**, pistola **52/52**, armas **79/79**, recorrido **28/28**, cierre sprint2 **67/67**, enemigos **25/25**, criaturas **42/42**, físicas **27/27**, ampliadas **287/287**, mapa **33/33**, colisiones **68/68**, spawn **940/940**. Son **2,003 comprobaciones** sumando la última ejecución de cada batería, sin duplicar la prueba con ventana. La repetición final de inventario ya no muestra las referencias OGG retenidas detectadas durante el desarrollo. Las advertencias deliberadas del generador se conservan como casos inválidos esperados.

Se corrigieron acceso a casa obstruido, consulta de zona durante salida del árbol, dependencia del autoload al precargar pruebas, liberación de voces al terminar escena y fondo del panel comercial que dejaba interferir el HUD. La prueba de la primera locomoción espera ahora navegación sincronizada con límite; el recorrido rodea armas físicas incorporadas el 20 de noviembre sin borrar obstáculos. Capturas de comercio a **800×600, 1280×720 y 1920×1080**, suministros y casa revisadas con renderizado. No equivalen a una partida humana ni a escuchar el balance de volúmenes.

Motor **4.7.2 Mono**, Jolt y Terrain3D 1.1.0; renderizado en AMD Radeon(TM) Graphics. **4.6.1 no ejecutado**. Evidencia `.godot/fase2-*.log` y `.godot/fase2-*.png`. Protocolo manual detallado en [FASE2-ECONOMIA-AUDIO.md](FASE2-ECONOMIA-AUDIO.md). Los registros anteriores conservan sus fechas: las referencias a comercio o dinero no recogible describen el estado anterior.

Casos manuales actualizados: BT-14 debe recuperar el dinero físico apuntado con E sin duplicación; BT-22 debe abrir ambos catálogos, comprar/vender y cerrar correctamente. Añadir persecución hacia el pueblo, casa, música por zonas, escucha de cinco canciones y las cuatro armas. Todos estos recorridos humanos siguen pendientes; no se declara terminada una beta ni el descanso/guardado.

## Escopeta, AK-47 y Rifle — 20 de noviembre de 2026

Godot 4.7.2 Mono, Jolt: **267 comprobaciones sin fallos**. `tests/armas_fuego.gd` **79/79** cubre presencia en main, recogida real por E/Area3D, independencia de datos, categoría de reserva, recarga, disparo, daño y paredes, dispersión por perdigón, cadencia automática, escala y orientación equipada, cambio de casilla, recarga guardada, lanzamiento y conservación de estado. Comprueba zoom/retícula del rifle, disparo apuntando, sensibilidad, restauración al soltar clic, bloqueo por menús, cambio/lanzamiento, foco y muerte. Regresiones: pistola **52/52**, inventario **87/87**, sprint1 **49/49**. La prueba de pistola espera la cadencia con reloj real, igual que el arma, para evitar adelantos del Timer en headless. Main **180 fotogramas**, sin errores.

Revisión visual de Escopeta, AK-47, Rifle y visor en capturas de **1280 × 720, Forward Plus/D3D12**. Se ajustaron escala y agarre para el esqueleto existente; se conservan escenas y colisiones originales. Registros `.godot/armas-tests.log`, `.godot/armas-regresion-*.log`, `.godot/armas-main.log`, `.godot/armas-vista.log`; imágenes `.godot/arma-*.png`. Para regenerar imágenes, ejecutar `tests/armas_fuego.gd` con renderizado y argumentos `-- --capturas`. No se realizó una sesión manual completa ni se repitieron las regresiones de criaturas en esta entrega.

Comprobación manual pendiente: recoger cada arma junto a los suministros, llenar su reserva con su caja, recargar con R, disparar caminando y mirando arriba/abajo; mantener y soltar clic con AK-47; activar el visor con clic derecho del Rifle y cerrarlo mediante menú, cambio de arma y muerte.

Actualización del 14 de noviembre: población objetivo ampliada a **120**. Prueba adaptada al nuevo máximo, a sus dos vacantes por muerte simultánea y a una vacante por generación fallida. Se conserva la validación física de todas las formas; el suelo se comprueba bajo la huella de apoyo real. Registro específico `.godot/spawn-120-pruebas.log`. Los resultados de 50 criaturas que siguen corresponden a la entrega anterior.

## Ecosistema automático — validación del 14 de noviembre de 2026

Ampliación posterior a 120: **940/940 comprobaciones**, 120 criaturas en 16 regiones y 123 generaciones válidas contando reposiciones; registro `.godot/spawn-120-pruebas.log`. Validación headless con Godot 4.7.2 Mono.

`tests/spawn_criaturas.gd`: **450 comprobaciones, 0 fallos**. Se alcanzan 50 criaturas en las 16 regiones, se valida espacio físico y separación, existe ubicación para las 14 especies y se comprueban los pesos con 30,000 muestras. Congelación con cuerpos activos, conservación de estado, histéresis, temporizador central, ruido suspendido, Avispa, paso especial del gigante tras reactivar, cadáver lejano, botín único, muertes simultáneas, retraso de reposición y recuperación tras búsqueda imposible: aprobados.

Regresiones actuales: criaturas ampliadas 286/286; físicas 27/27; criaturas 42/42; enemigos 25/25; cierre sprint2 67/67; mapa 33/33; colisiones 68/68; sprint1 49/49; vitales 43/43; combate 41/41; pistola 52/52; inventario 87/87; recorrido 28/28. Total de esta entrega: **1,298 comprobaciones**. Editor y main 1,200 fotogramas correctos. Ejecutado headless con **Godot 4.7.2 Mono**; no se realizó partida visual ni se validó **4.6.1**. Registros `.godot/spawn-*.log` y detalle en [SPAWN-CRIATURAS.md](SPAWN-CRIATURAS.md).

**Fecha de elaboración:** 5 de noviembre de 2026. **Revisión:** 13 de noviembre de 2026.
**Versión evaluada:** prototipo actual con combate, inventario, mochila recuperable y consumible de curación.
**Tipo de reporte:** recopilación de resultados registrados y guía de pruebas básicas para participantes de beta.

## Cierre actual de fase 1 — 13 de noviembre

Actualización posterior: ampliación de las diez escenas nuevas verificada por `tests/criaturas_ampliadas.gd` **286/286**. Incluye vuelo de Avispa sobre pendiente real, daño por proyectil compartido, animaciones y botín, paso de cuatro gigantes por formas reales de árbol/roca, restauración de bloqueo y regeneración. Regresiones: colisiones **68/68**, criaturas físicas **27/27**, enemigos **25/25**, criaturas **42/42**, cierre sprint2 **67/67**, mapa **33/33**. Main arranca 180 fotogramas sin errores. Ejecutado con Godot **4.7.2 Mono**, sin partida visual ni certificación en **4.6.1**. Archivos, clips, excepciones y revisión pendiente en [CRIATURAS.md](CRIATURAS.md); evidencia en `.godot/ampliacion-*.log` y PROGRESO.md.

La caja plana está retirada, el relieve conservado y la navegación generada sobre terreno y obstáculos. Terreno con colisión completa, inicio/suministros en el pueblo y luz duplicada eliminada. Pruebas actuales: mapa 33/33; colisiones 68/68; criaturas físicas 27/27; inventario 87/87; recorrido 28/28; sprint1 49/49; vitales 43/43; combate 41/41; pistola 52/52; enemigos 25/25; criaturas 42/42; cierre sprint2 67/67. Las pruebas de suelo usan el relieve real.

Se revisaron capturas del pueblo/acceso, bosque y nieve/arena. Medición de tres vistas a 1152 × 720, Forward Plus/D3D12, Ryzen 7 5800X + RTX 3080: 164–167 FPS medios, p95 15.1–15.3 ms, monitor de física 10.5–15.5 ms, memoria estática del motor ~245.4–245.6 MiB. Evidencia `.godot/fase1-rendimiento.json`, `.godot/fase1-vista-*.png` y `.godot/fase1-*.log`. Estas mediciones no representan memoria total ni una sesión humana larga.

Los casos BT-17 a BT-21 tienen cobertura automatizada y visual representativa en este cierre; no se certifica cada recorrido humano posible. Las tablas siguientes conservan antecedentes previos y propuestas de pruebas manuales. TERR-01 y TERR-02 quedaron resueltos. NAV-01 a NAV-04 son antecedentes del mapa antiguo: los escenarios actuales de persecución/defensa pasan, sin afirmar que se recrearon aquellas jaulas. Comercio y casa siguen pendientes en fase 2.

## 1. Objetivo y alcance

Revisar que el jugador pueda moverse, usar armas, recoger y administrar objetos, curarse, morir y recuperar sus pertenencias. El alcance corresponde a lo implementado; no certifica una beta completa ni el ciclo futuro de comercio, días y guardado.

Este documento se elaboró revisando el código, las escenas, las pruebas y [PROGRESO.md](PROGRESO.md). La revisión del 13 de noviembre ejecutó colisiones de Terrain3D, recorrido de inventario/consumo/muerte y arranque de main. No se realizó una partida manual ni se repitió toda la batería histórica. Los resultados distinguen fechas y los casos manuales propuestos permanecen pendientes.

## 2. Entorno y evidencia disponible

- Proyecto Godot, escena principal `Mapa/main.tscn`, física Jolt y renderizado configurado para Windows con D3D12.
- Validación registrada del 16 de octubre: Godot 4.7.2, pruebas sin ventana y pruebas de inventario con ventana a 1152 × 720 usando OpenGL Compatibility.
- Registro del 5 de noviembre: recorrido automatizado sobre el mapa real y comprobaciones de inventario. Una simulación automatizada no sustituye la observación de una persona jugando.
- No se dispone aquí de una evaluación de rendimiento con equipo objetivo ni de una exportación de Windows validada fuera del editor.

## 3. Resultados registrados

| Fecha del registro | Prueba | Comprobaciones aprobadas | Cobertura principal |
| --- | --- | --- | --- |
| 16/10/2026 | `tests/sprint1.gd` | 49/49 | Equipamiento, iconos, entradas e interfaces. |
| 16/10/2026 | `tests/vitales.gd` | 43/43 | Vida, stamina, muerte, penalización y vacío. |
| 16/10/2026 | `tests/combate.gd` | 41/41 | Golpes, alcance, obstáculos y cancelación. |
| 16/10/2026 | `tests/pistola.gd` | 49/49 | Disparo, cargador, recarga, HUD y estado del arma. |
| 16/10/2026 | `tests/enemigos.gd` | 25/25 | Enemigo base, daño, navegación y vida. |
| 16/10/2026 | `tests/criaturas.gd` | 42/42 | Animaciones, ruido, huida y agresión. |
| 16/10/2026 | `tests/sprint2_cierre.gd` | 67/67 | Botín, cadáveres, cajas, proyectil y muerte. |
| 16/10/2026 | `tests/criaturas_fisica.gd` | 23/27 | Movimiento físico y encuentros; cuatro fallos conocidos. |
| 16/10/2026 | `tests/inventario.gd` con ventana | 89/89 | Inventario, cursor real, cámara y Q sobre casillas. |
| 05/11/2026 | `tests/inventario.gd` sin ventana | 87/87 | Casillas, peso, recogida, recarga y recuperación. |
| 05/11/2026 | `tests/sprint3_recorrido.gd` | 28/28 | Consumible, barra de uso, carga de 25 kg, muerte y recuperación. |

No se suman estos resultados como una única ejecución: corresponden a fechas y modalidades distintas y parte de la cobertura se repite. En el recorrido automatizado, las veinte unidades de carne se incorporaron mediante la API del inventario, no mediante veinte recogidas manuales.

### Resultados nuevos del 13 de noviembre — Terrain3D

Godot 4.7.2 Mono y Jolt, sobre el árbol actual. `tests/terrain_colisiones.gd`: **64/66**; falla la clasificación decorativa antigua del ID 3 (ahora Cactus) y la expectativa de siete tipos físicos colocados (ahora ocho). El generador produce 5,828 formas y 911 cuerpos para 5,151 instancias físicas de un total de 30,691. No hay todavía una consulta física específica para Cactus en esa prueba.

`tests/sprint3_recorrido.gd`: **28/28**; main: arranque de 180 fotogramas, salida 0. El arranque repetido fuera del sandbox no emitió errores; dentro aparecía un error de lectura de certificados de Windows. No hay medición nueva de FPS ni validación de exportación. Registros `.godot/revision-documentacion-terrain.log`, `.godot/revision-documentacion-recorrido.log` y `.godot/revision-documentacion-main.log`.

La navegación plana y las pruebas antiguas que exigen altura cero requieren adaptación al relieve. NAV-01 a NAV-04 conservan su carácter de incidencias históricas de octubre; no se reprodujeron en esta revisión. Detalles en [COLISIONES-TERRAIN3D.md](COLISIONES-TERRAIN3D.md).

## 4. Casos básicos para una sesión de beta test

**Estado de todos los casos de esta tabla: pendiente de ejecución manual.** Preparar una sesión nueva y registrar el equipo, resolución y versión probada. Usar los controles del [manual de usuario](manual_usuario.md).

| ID | Caso y pasos | Resultado esperado |
| --- | --- | --- |
| BT-01 | Iniciar el proyecto; caminar con WASD, girar con el ratón y saltar con Espacio estando en el suelo. | El mapa carga, la cámara responde y el jugador se mueve sin quedar bloqueado. |
| BT-02 | Correr con Shift y dirección; detenerse y esperar. | La stamina baja al correr, se recupera tras descansar y Shift estando quieto no la gasta. Al agotarse, se camina hasta recuperar el umbral. |
| BT-03 | Acercarse al bate, katana y pistola; pulsar E y seleccionar con 1, 2 y 3. | Se recogen si hay capacidad; aparecen iconos y el objeto seleccionado se muestra en la mano. |
| BT-04 | Golpear una criatura cercana con bate o katana; repetir y probar con un obstáculo delante. | Hay daño confirmado y gasto de stamina; se respeta el intervalo entre golpes y no se daña a través del obstáculo. |
| BT-05 | Recoger la pistola, usar E en su caja de munición, recargar con R y disparar. | La pistola nueva comienza vacía; el cargador admite 8 balas y la reserva hasta 40. La recarga tarda 1.2 s y el disparo consume una bala. |
| BT-06 | Iniciar recarga, guardar la pistola en la mochila y volver a equiparla; después tirarla y recogerla. | Se conservan cargador y recarga; no aparecen municiones duplicadas. |
| BT-07 | Derrotar una criatura; apuntar a su botín a menos de 2 m y pulsar E. Repetir detrás de una pared. | Se recoge una unidad por interacción válida; la pared bloquea la recogida. El recurso permanece si falta capacidad. |
| BT-08 | Abrir I; pulsar una casilla ocupada y luego otra compatible; intentar poner un recurso en la barra rápida. | Se mueve o intercambia el objeto sin duplicarlo; los recursos solo se admiten en la mochila. |
| BT-09 | Reunir carga suficiente para superar 24 kg; intentar llegar a 30 kg y recoger más. | Disminuye la velocidad por encima de 24 kg; a 30 kg no hay desplazamiento voluntario ni salto. Se rechaza exceder la capacidad. Si faltan objetos para prepararlo, registrar el caso como no ejecutado. |
| BT-10 | Con I abierto, situar el cursor sobre un objeto propio y pulsar Q; cerrar el inventario. | Se suelta una unidad física, baja el peso y vuelve la movilidad si había sobrecarga. Q sobre una casilla vacía no hace nada. |
| BT-11 | Recoger PiernaPollo y equiparla con vida reducida; mantener clic izquierdo 1 s. Probar también soltando antes y con vida llena. | La barra muestra progreso; completar cura hasta 25 y consume una unidad. Cancelar o tener vida llena no consume. |
| BT-12 | Abrir inventario y menú con Escape; intentar moverse o atacar; cerrar. | Las interfaces liberan el cursor y bloquean controles del jugador; al cerrar se recuperan. El mundo sigue activo. |
| BT-13 | Morir con objetos en ambas secciones y huecos; regresar a la mochila, apuntar y pulsar E; recuperar por clic. | Se reaparece en el punto inicial con vida y stamina restauradas. El cofre conserva posiciones y estado de objetos; se recuperan según espacio y peso. Las reservas de munición permanecen. |
| BT-14 | Revisar saldo antes y después de morir. | Se descuenta el 20 %, redondeado hacia arriba, una sola vez. Con saldo 100 quedan 80. El dinero perdido aparece físicamente, pero su recogida no está implementada. |
| BT-15 | Observar venado, Triceratops, Rex y araña desde posiciones seguras; probar ruido, agresión y persecución. | El venado huye; el Triceratops responde al daño; Rex y araña son hostiles. Registrar bloqueos con coordenadas y obstáculo; distinguir los casos nuevos de los antecedentes entre jaulas. |
| BT-16 | Recorrer zonas con botín y obstáculos; revisar HUD e inventario a la resolución del participante. | Textos e iconos legibles, objetos localizables y sin bloqueos de interacción. Documentar cualquier problema visual o físico. |

### Casos adicionales para el mapa actual

| ID | Caso y pasos | Resultado esperado |
| --- | --- | --- |
| BT-17 | Recorrer desde el inicio al pueblo y volver, pasando por accesos, desniveles y diferentes superficies. | Suelo coherente, accesos transitables y sin barreras invisibles; registrar cualquier efecto de la caja plana heredada. |
| BT-18 | Activar formas visibles antes de iniciar; probar árboles, cactus, tocones y rocas desde varios lados y regiones. | Formas alineadas, personaje bloqueado por obstáculos físicos; plantas y CaminoRoca sin colisión del generador. Roca1 y Roca3 conservan dos formas. |
| BT-19 | Perseguir/huir con criaturas en pendientes y alrededor de edificios. | Rutas alcanzables sobre el relieve; registrar desvíos, bloqueos o diferencias de altura. Este caso puede fallar mientras siga la navegación plana. |
| BT-20 | Soltar objetos y morir en una pendiente, junto a edificios y lejos del origen; regresar al cofre. | Botín accesible, inventario íntegro y recuperación sin duplicaciones; comprobar ubicación tras caída al vacío. |
| BT-21 | Recorrer pueblo y zonas densas con el renderizado habitual. | Registrar FPS, tiempo de física, memoria, equipo y resolución; detectar caídas persistentes y problemas de luz. No hay presupuesto de rendimiento aprobado todavía. |
| BT-22 | Acercarse a Granjero y Traficante y revisar los puestos. | Confirmar su presencia y colisiones; la ausencia actual de comercio/diálogo es una función pendiente. |

## 5. Incidencias y límites conocidos

| ID | Situación registrada | Impacto y seguimiento |
| --- | --- | --- |
| NAV-01 | Triceratops → jugador a través de las jaulas. | Puede perseguir contra una colisión; pendiente de corregir navegación. |
| NAV-02 | Rex → venado a través de las jaulas. | La caza puede quedar bloqueada por el recinto. |
| NAV-03 | Rex → Triceratops a través de las jaulas. | El depredador puede no alcanzar a la presa. |
| NAV-04 | Respuesta defensiva del Triceratops entre recintos. | La defensa puede fallar por la ruta disponible. |
| TERR-01 | Dos expectativas de tests/terrain_colisiones.gd anteriores al cactus. | Actualizar clasificación del ID 3 y número de tipos; ampliar consulta física al nuevo tipo. |
| TERR-02 | Navegación plana y caja de suelo heredadas junto a Terrain3D. | Revisar rutas, pendientes, huecos y apoyo; no se da por validado el mapa por arrancar sin errores. |
| VIS-01 | Partida manual completa y revisión en otras resoluciones pendientes. | Falta validar comodidad, legibilidad y dispersión entre obstáculos; no es un defecto visual confirmado. |

El comercio, el guardado/carga, las pilas, los días y el descanso en casa están fuera del alcance funcional actual. Su ausencia es una función pendiente, no un resultado aprobado de pruebas. El contenido del mundo y las mochilas solo persiste durante la sesión.

## 6. Criterio de cierre y dictamen histórico, anterior al cierre de fase 1

Los registros respaldan la lógica básica de combate, inventario, curación y recuperación. **La validación manual básica sigue abierta** y la navegación del terreno actual está pendiente de integración, con cuatro fallos históricos entre jaulas; no procede declarar terminada la beta completa.

Para cerrar esta revisión básica se necesita ejecutar los casos aplicables, registrar los no ejecutados con su motivo, corregir los fallos que bloqueen el recorrido y repetir sus casos afectados. Rendimiento, exportación y ciclo completo de juego requieren validaciones adicionales.

## 7. Formato de registro para participantes

- **Participante / fecha:**
- **Versión o commit / forma de inicio (editor o exportación):**
- **Equipo, sistema operativo y resolución:**
- **Caso BT / resultado (aprobado, fallido o no ejecutado):**
- **Pasos realizados y condiciones iniciales:**
- **Resultado esperado / resultado observado:**
- **Frecuencia e impacto:**
- **Captura o video, si se dispone de ellos:**

## 8. Referencias

- [PROGRESO.md](PROGRESO.md): fechas, resultados y revisión manual pendiente.
- [FLUJO-TRABAJO.md](FLUJO-TRABAJO.md): alcance implementado y trabajo futuro.
- [tests](tests/): scripts de comprobación automatizada.
- [Manual de usuario](manual_usuario.md): instrucciones de juego de esta versión.
