# Fase 3 — zonas, encuentros y días

Implementación del 21 de noviembre de 2026. Continúa la arquitectura de fase 2. La validación usa Godot **4.7.2 Mono**, Terrain3D 1.1.0, Jolt y Forward Plus/D3D12. No certifica Godot 4.6.1 ni una partida humana completa. Resultados finales en [PROGRESO.md](PROGRESO.md) y [pruebas.md](pruebas.md).

Cierre automático: **165/165** de fase 3 sin ventana, **177/177** con ventana y capturas en tres resoluciones. Sumando las regresiones ejecutadas: **1999 comprobaciones, 0 fallos**. Editor y main cargan sin errores. Aceptación manual pendiente; instrucciones al final.

## Spawner y presupuesto

Se amplía `CreatureSpawnManager`, sin añadir un segundo generador. Main sigue teniendo un único spawner, catorce especies, objetivo configurable de **60 cuerpos registrados**, activación a 100 m, congelación después de 110 m y comprobación de distancia cada 0.5 s. Los cadáveres cuentan hasta salir del árbol: el número de vivos nunca supera el presupuesto total. La congelación conserva registro, colisiones, vida y estado; no libera plazas.

`estado_poblacion()` distingue registradas, vivas, activas, inactivas, cadáveres, pendientes de renovación y vacantes. Pendientes es un subconjunto de vivas, no población adicional. Se conserva el objetivo 60 previamente solicitado y medido; no se presenta como un límite universal de hardware.

Se conservan consultas sobre las formas originales, nueve muestras bajo el apoyo, pendiente máxima de 30°, variación de 0.35 m, suelo finito, navegación normal o de gigantes, separación física de otras criaturas y margen mínimo de 40 m más radio respecto al jugador. `ZonaSegura` excluye el pueblo amurallado/castillo funcional con el radio completo. No hay otro castillo independiente identificado en la escena actual. No se cambian capas, máscaras ni excepciones de gigantes.

La generación mantiene un intervalo de 0.2 s, hasta 32 intentos y 1.5 ms de búsqueda. El presupuesto limita la búsqueda, no garantiza el tiempo de carga/instanciación de un modelo. Las escenas ya enlazadas y los perfiles físicos se reutilizan. El fallo conserva la vacante y la especie para reintentar sin favorecer sistemáticamente a especies fáciles de colocar.

## Tres zonas sobre el mapa existente

Los recursos `Mapa/ZonasPeligro/*.tres`, de clase `ZonaPeligro`, definen rectángulos X/Z, nombre, dificultad, peso de población y pesos de especies. No se modifica el terreno ni se crean biomas ficticios. La planificación no fijaba coordenadas o un reparto diferente: se eligen franjas progresivas desde el pueblo hacia el norte. El HUD indica la zona actual fuera del refugio, con consulta central cada 0.5 s y cambios de texto solo al cruzar límites.

| Zona | Límites X/Z | Distribución |
| --- | --- | --- |
| 1 · Praderas del pueblo, baja | X -512..512; Z 160..512 | Araña; Alpaca, Vaca, Venado y Reno; Brontosaurio y Estegosaurio neutrales. Excluye Rex, Velociraptor, Zombie y Avispa. |
| 2 · Tierras centrales, media | X -512..512; Z -160..160 | Araña, Zombie, Avispa; Venado, Parasaurio, Toro y Velociraptor; Triceratops y Estegosaurio. |
| 3 · Frontera norte, alta | X -512..512; Z -512..-160 | Más peso de Zombie/Avispa, Velociraptor y Rex; Toro, Reno y Triceratops como alternativas. |

Cada punto debe existir en una región real de Terrain3D y la huella debe quedar dentro de su zona. El borde exterior máximo es exclusivo. Los márgenes entre franjas evitan criaturas atravesando límites al nacer; después su movimiento natural puede cruzarlos. No son muros ni jaulas nuevas. Las zonas seguras tienen prioridad.

La población se reparte por carga relativa al peso zonal, incluyendo plazas reservadas y cadáveres. Los tres pesos iniciales iguales reparten aproximadamente un tercio del presupuesto a cada zona. Dentro de cada una se conserva el sorteo de tamaños **50/30/20** y se ponderan las especies permitidas. No se cambian vida, daño, velocidad, botín ni comportamiento de ninguna especie. Un tamaño sin candidatos renormaliza los restantes. El selector sin zona conserva el contrato anterior para las pruebas del catálogo completo.

La batería integrada comprueba encuentros generados en las tres franjas, rutas de ida/regreso al pueblo y paseo local, usando capa 1 normal y capa 2 en el mapa independiente de gigantes. Las comprobaciones de formas reales, apoyo, activación, muerte y respawn continúan en `spawn_criaturas`, `criaturas_fisica` y `criaturas_ampliadas`. Esto no garantiza que todas las posiciones aleatorias futuras o todos los pasos estrechos sean transitables por todas las dimensiones: registrar cualquier atasco de una partida con posición y especie.

## Días y descanso

`Mapa/SistemaDias.gd` es un nodo de main, no un autoload persistente entre partidas. Empieza en **Día 1**, sin reloj de avance automático. El HUD se actualiza mediante señal únicamente al cambiar de día.

E en Casa6, entrada **(-172.8, 0.05, 364)**, conserva el checkpoint y abre el panel existente ampliado. El botón **Dormir y finalizar el día** confirma el descanso. El servicio valida casa real registrada, alcance con línea de visión, jugador vivo, panel correcto y día esperado. Un cerrojo impide reentrada; la solicitud conserva el día original y el panel retira el botón después del éxito. Doble clic o repetir la solicitud no incrementa otro día. Se puede cerrar el resumen con Continuar/Escape o I. El panel se cierra si se pierde el alcance o desaparece la casa; oculto detiene su temporizador.

El descanso toma una copia del resumen, incrementa exactamente una vez y limpia los acumuladores antes de emitir señales. El inventario, ejemplares de arma, selección, recargas pendientes, reservas, saldo, vida y stamina conservan su estado. Dormir no concede curación adicional: continúa la regeneración existente. La sesión y su contador no se guardan todavía en disco; guardado sigue siendo fase 4.

| Resumen | Evento y criterio |
| --- | --- |
| Día completado y nuevo día | Contador del servicio al confirmar descanso. |
| Criaturas eliminadas | Transición única a muerto con atacante del grupo Jugador. La depredación entre criaturas y la retirada por renovación no cuentan. |
| Botín obtenido, por recurso | Recogida física aceptada; nunca inventario final ni número de cadáveres. Una marca en los datos del ejemplar impide volver a contarlo tras soltarlo, recuperarlo o cambiar de día. |
| Dinero ganado | Señal comercial de venta confirmada, con importe canónico. |
| Dinero gastado | Señal comercial de compra confirmada, con importe confirmado. |
| Dinero recuperado | Importe exacto del dinero físico devuelto, separado de ingresos. La penalización de muerte no se considera una compra. |

Las transacciones rechazadas no emiten éxito ni modifican las estadísticas. Recoger oro no aumenta el saldo; venderlo sí. Recuperar un cofre no vuelve a contar sus recursos como botín. La recogida protege también llamadas reentrantes desde señales antes de completar la eliminación del cuerpo.

## Renovación y conservación

Cada registro conserva zona y día de generación. Dormir actualiza una única generación deseada: varios descansos no apilan listas de criaturas ni recompensas. Por intervalo se retira como máximo **un vivo antiguo** situado más lejos del umbral de desactivación más su radio. Los encuentros cercanos siguen existiendo y quedan pendientes hasta alejarse el jugador. Retirar no llama a morir, no genera botín y no registra bajas. El frame de retirada no instancia otro actor.

Solo `tree_exited` libera la plaza y programa el reemplazo con los **2 s** existentes; mantiene la zona. Nuevas instancias se generan progresivamente, con el presupuesto y validaciones habituales, y reciben el día más reciente. Las comprobaciones de renovación se omiten cuando ya no quedan pendientes. El cambio no reconstruye main, Terrain3D, colisiones, música ni navegación.

Los cadáveres siguen su duración exportada, **10 s** por defecto, incluso lejos del jugador. No se borran por dormir. El botín físico queda en la escena, independiente del emisor. **Mochilas y objetos recuperables permanecen durante la sesión sin caducidad diaria**, incluidas mochilas vacías. No se inventa un vencimiento para controlar memoria: Jolt permite dormir a los recursos en reposo. Una sesión indefinida puede acumular pertenencias persistentes; retirarlas exige una regla de juego posterior explícita.

## Armas y rendimiento

- AK-47: desplazamiento propio de cámara **Y -0.01 m**, conservando punto de empuñadura configurado, escala, orientación, daño, cargador 30, cadencia 0.12 y recarga 2.4 s. Las otras armas usan desplazamiento cero.
- Rifle: cargador **1**, reserva máxima/base **15**, recarga existente de 2.8 s y recarga automática tras cada disparo cuando hay reserva. Sin reserva queda vacío. AK admite **200** en reserva. Pistola/escopeta conservan 40/30 y todos sus datos. Las reservas empiezan vacías como antes; cajas rellenan hasta el máximo y tiendas venden los mismos paquetes completos. Es una modificación de los máximos que ya eran la fuente canónica, no una nueva concesión de munición inicial.
- Visor: referencia normalizada X **-0.00625** del viewport (8 px en 1280), compartida por dibujo, `project_ray_normal`, orientación y punto físico de impacto. FOV 18 y cancelaciones conservados. Con zoom desactivado vuelve al centro. La trayectoria visual sale del cañón hacia el impacto resuelto por el rayo, manteniendo la arquitectura existente.
- Armas del suelo sin `_process`/física de arma innecesarios; cuerpos físicos permanecen. Los paneles de casa y comercio detienen sus consultas de alcance al ocultarse. El sistema diario trabaja por eventos. No se añade polling por criatura, pooling sin medición ni clones de administradores de audio.
- Se mantienen percepción escalonada a 0.12 s, rutas reutilizadas a 0.25 s, visión cacheada, congelación completa, culling a 180/45 m y caché/polifonía de audio anteriores. No se atribuye su mejora a esta fase.
- Se verifican las limpiezas existentes de bala visual (0.5 s) y proyectil enemigo (alcance de 20 m); no se recorta el tiempo de acciones válidas. Se añade grupo de diagnóstico a balas visuales. El medidor registra también población por estado, nodos, huérfanos y proyectiles.

## Mediciones ejecutadas

Equipo de esta sesión: **Ryzen 7 5800X, RTX 3080**, Forward Plus/D3D12, **1280×720**, VSync desactivado durante la medición. Población real 60; 300 fotogramas por vista después de calentamiento.

| Vista | FPS medios | Fotograma p95 | Criaturas activas |
| --- | --- | --- | --- |
| Pueblo | 217.5 | 6.238 ms | 3 |
| Acceso exterior | 193.1 | 6.901 ms | 3 |
| Centro | 315.3 | 4.396 ms | 1 |

Recorrido automático de cámara de 20 s: **192.1 FPS**, media **5.206 ms**, p95 **7.016 ms**, máximo **20.783 ms**, **0** fotogramas >50 ms. Llenado en **65.09 s**, con **2** picos >50 ms, máximo **459.63 ms**. No se afirma haber eliminado los picos de carga. Final: 60 vivas, 4 activas/56 inactivas, 3433 nodos, **0 huérfanos**, 0 balas/proyectiles pendientes, un Ambient y un Music. Memoria estática del motor **310.72 MiB**; no es RAM/VRAM total del proceso.

Comparación **sin renderizado** en el mismo equipo, mismo recorrido y objetivo de población:

| Medida | Antes de fase 3 | Después |
| --- | --- | --- |
| Llenado de 60 | 53.64 s | 59.03 s |
| Recorrido, media | 6.912 ms | 6.907 ms |
| Recorrido, p95 | 9.814 ms | 9.200 ms |
| Recorrido, máximo | 30.346 ms | 28.662 ms |
| Fotogramas >50 ms durante recorrido | 0 | 0 |
| Memoria estática del motor | 273.51 MiB | 272.92 MiB |

No se deduce un porcentaje de mejora: las zonas cambian especies/ubicaciones y la cantidad de IA activa; una semilla no fija los mismos resultados con búsquedas limitadas por tiempo. El llenado restringido por zonas tarda más en esta muestra. La comparación sin ventana no mide FPS gráficos. No se compara contra mediciones históricas de otro hardware. El recorrido automático no es una partida ni una prueba de estrés con 60 IA combatiendo a la vez; combate y depredación tienen pruebas funcionales independientes. Sigue pendiente el profiling de una partida humana prolongada con múltiples combates.

Evidencia local: `.godot/fase3-antes.json`, `fase3-despues.json`, `fase3-rendimiento.json` y sus logs. Las capturas de AK, visor y resumen se revisaron visualmente; la prueba del visor comprueba además rayos/impactos a 5, 30 y 120 m.

## Archivos de esta fase

**Creados:** `Mapa/ZonaPeligro.gd`, `Mapa/ZonasPeligro/bajo.tres`, `medio.tres`, `alto.tres`, `Mapa/SistemaDias.gd`, `tests/fase3.gd`, sus UID de scripts y este documento.

**Modificados:** `Mapa/CreatureSpawnManager.gd`, `SpawnCriaturas/SpawnCriaturas.tscn`, `Pueblo/Pueblo.tscn`, `main.tscn`; `Estructuras/Casa/CasaFuncional.gd`; `Enemigos/Enemigo.gd`, `Animales/AnimalPasivo.gd`, `Dinosaurios/Herviboros/HerbivoroNeutral.gd`; `Objetos/Recursos/RecursoMundo.gd`, `ArmaFuego.gd`, `ArmaFuegoData.gd`, `Bala.gd`, `AK-47/item_ak47.tres`, `Rifle/item_rifle.tres`; `Personajes/MunicionJugador.gd`, `Player/ui_casa.gd`, `ui_comercio.gd`, `mira_telescopica.gd`, `InteraccionRecursos.gd`; `tests/armas_fuego.gd`, `fase2.gd`, `sprint2_cierre.gd`, `rendimiento.gd`; AGENTS.md, FLUJO-TRABAJO.md, SPAWN-CRIATURAS.md, FASE2-ECONOMIA-AUDIO.md, manual_usuario.md, PROGRESO.md y pruebas.md.

Se conservan los cambios previos del propietario, modelos, regiones y mallas horneadas. Las capturas/JSON/logs locales quedan en `.godot/` y no se versionan. No hay proyecto `.csproj`/`.sln` propio que compilar; los scripts C# del proveedor no constituyen la lógica nueva. La prueba del editor y las limitaciones de Windows se registran junto a los resultados.

## Reproducción y aceptación manual

```powershell
$godotFase3 = 'C:/Users/prisp/OneDrive/Documentos/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe'
& $godotFase3 --headless --path . --script res://tests/fase3.gd --log-file .godot/fase3-tests.log
& $godotFase3 --headless --path . --script res://tests/spawn_criaturas.gd --log-file .godot/fase3-spawn_criaturas.log
& $godotFase3 --path . --resolution 1280x720 --script res://tests/fase3.gd --log-file .godot/fase3-visual.log -- --capturas
& $godotFase3 --path . --resolution 1280x720 --script res://tests/armas_fuego.gd --log-file .godot/fase3-armas-visual.log -- --capturas
& $godotFase3 --path . --script res://tests/rendimiento.gd --log-file .godot/fase3-rendimiento.log -- --salida=res://.godot/fase3-rendimiento.json
```

1. F5: comprobar Día 1, recoger equipo/cajas y salir por el acceso. En el exterior aparece Zona 1. Combatir y recoger recursos apuntando con E; anotar bajas y cantidades.
2. Regresar, vender y comprar en ambos puestos; anotar importes aceptados y probar un rechazo. Llegar al cartel de Casa6 y usar E. Dormir y comparar el resumen con lo anotado. Repetir clics: solo debe comenzar Día 2.
3. Continuar, salir y alejarse de los encuentros previos: se renuevan gradualmente. Explorar hacia el centro (cruce Z 160) y hacia el norte (cruce Z -160), comprobando avisos y dificultad. Revisar especialmente gigantes y pasos estrechos.
4. Día 2: repetir combate, botín y comercio con cantidades distintas. Dejar recursos en el campo, soltar/recoger uno propio y mantener una mochila de muerte pendiente. Dormir: comienza Día 3 con cifras exclusivas del Día 2, sin contar dos veces lo soltado o dinero devuelto. Recuperar la mochila tras los dos descansos.
5. Disparar rifle con y sin zoom a blancos cercanos y lejanos. Debe cargar una bala por recarga, consumir una de reserva y respetar el visor desplazado. Agotar reserva; probar inventario, muerte, recuperación y compra de paquetes. Revisar AK durante reposo, carrera, disparo y recarga y escuchar sus sonidos.
6. Ejecutar una sesión prolongada con combate en las tres zonas y revisar profiler/FPS, navegación, balance, audio y legibilidad. Capturas y simulaciones no sustituyen esta aceptación humana. No hay guardado en disco ni iluminación dinámica nueva.
