# Fase 2 — pueblo, economía y audio

**Actualización de fase 3, 21 de noviembre:** Casa6 incorpora descanso y resumen, Día 1 inicial y avance exclusivamente al dormir. `SistemaDias` registra transacciones confirmadas y separa ingresos, gastos y dinero recuperado. Las reservas canónicas pasan a **15/200/30/40**, empezando vacías; paquetes/precios y rechazo de compra parcial se conservan. Rifle carga una sola bala. Panel comercial detiene consultas de alcance al ocultarse. Detalles y evidencia en [FASE3-ENCUENTROS-DIAS.md](FASE3-ENCUENTROS-DIAS.md). Las cifras y exclusiones de alcance siguientes describen la entrega original de fase 2.

Actualización de rendimiento del 21 de noviembre: objetivo de **60 criaturas**, generación más repartida, percepción/rutas reutilizadas y culling visual sin retirar colisiones. Audio protegido contra administradores o voces musicales duplicados; AmbienteBosque continúa junto a una sola pista. Clips configurados aislados sin copiar todo el catálogo de animaciones. Resultados ejecutados y medición posterior en [PROGRESO.md](PROGRESO.md). Las cifras anteriores conservan su fecha.

Implementación del 21 de noviembre de 2026. La implementación está integrada; la partida manual completa y la escucha del balance quedan pendientes. Descanso, días y guardado conservan sus fases posteriores en [FLUJO-TRABAJO.md](FLUJO-TRABAJO.md).

## Pueblo e interacción

Granjero ofrece PiernaPollo y compra carne, huesos, piel y oro. Traficante vende bate, katana, pistola, Escopeta, AK-47, Rifle y paquetes de las cuatro reservas. Son los dos personajes que ya estaban en main; se conservan sus modelos, posiciones, colisiones y áreas.

E utiliza `InteraccionRecursos`: primero recurso/cofre apuntado y después el puesto o casa más cercano al alcance, con línea de visión. Los NPC usan el radio de sus esferas originales. `abrir_interfaz` y `cerrar_interfaz` siguen controlando cursor, bloqueo de movimiento/cámara/ataques y exclusión de otras interfaces. Escape o el botón cierran; alejarse del comerciante o eliminarlo también cierra. I cambia al inventario existente. El mundo sigue activo.

La entrada de **Casa6** es la Casa del cazador. Su marcador se encuentra en **(-172.8, 0.05, 364)**, fuera de la colisión original. El cartel permite localizarla. E fija allí la reaparición durante la sesión y abre el panel del refugio. La regeneración habitual continúa; no se concede una curación adicional ni se adelanta el sistema de dormir/avanzar días. El punto inicial permanece como reaparición hasta usar la casa.

## Catálogos y reglas económicas

Los recursos `Personajes/Comercio/armas.tres` y `suministros.tres` son editables en el inspector. Las compras de objetos usan `ItemData.precio`, escenas e iconos existentes. Las tiendas tienen existencias ilimitadas, indicadas en pantalla; cada compra entrega una unidad y cada unidad ocupa una casilla. No se introduce otro inventario ni apilamiento.

| Operación | Precio inicial |
| --- | --- |
| PiernaPollo | $10 |
| Bate / Katana / Pistola | $25 / $100 / $150 |
| Escopeta / AK-47 / Rifle | $400 / $700 / $900 |
| 5 tirador / 30 asalto / 6 escopeta / 8 pistola | $15 / $20 / $12 / $8 |
| Venta de carne / huesos / piel / oro, por unidad | $8 / $4 / $6 / $40 |

Son valores iniciales para probar el ciclo; no representan un equilibrio certificado en una partida prolongada. Se conservan los suministros y cajas reutilizables del inicio que ya existían. Su retirada o conversión en artículos de pago requeriría una decisión de equilibrio posterior.

`ComercioJugador`, componente del jugador, valida el puesto activo, alcance, estado vivo, artículo, precio positivo, cantidad, saldo y las reglas del inventario antes de modificar nada. La venta admite una cantidad elegida, valida todas sus unidades y usa el precio canónico del catálogo, no un precio alterado del ejemplar. Las armas nuevas empiezan descargadas y se duplican mediante `Inventario.agregar_item`; movimientos y recuperación conservan sus ejemplares.

La operación es síncrona, sin `await`. Un cerrojo común a ambos puestos bloquea llamadas reentrantes. El identificador creciente rechaza solicitudes repetidas y una espera de 300 ms protege contra doble clic; el panel deshabilita botones durante 320 ms. Las señales de inventario/reserva se retienen mientras se actualizan ambos lados y se emiten después de confirmar, con una sola señal comercial de éxito. Un rechazo conserva saldo, referencias, posiciones, peso y reservas. Se protege también el límite entero del saldo.

La munición mantiene la excepción documentada: entra en `MunicionJugador`, sin casillas ni peso, con máximos **10/120/30/40**. Se rechaza un paquete si no cabe completo; no hay cobros por cartuchos descartados. Armas y consumibles conservan las 23 casillas, tipos compatibles y capacidad de 30 kg existentes.

## Oro, muerte y recuperación

El saldo sigue empezando en $100. El oro es un objeto de 1 kg: recogerlo no da dinero; venderlo al Granjero sí. Al morir se mantiene la pérdida del 20 %, redondeada hacia arriba, una sola vez; las 23 pertenencias pasan al cofre y las reservas permanecen en el jugador.

**Decisión para el dinero físico:** la documentación no establecía una recogida definitiva. Se completa con el mismo rayo de 2 m y E que los recursos, respetando paredes. Devuelve exactamente `RecursoMundo.cantidad` al saldo, sin ocupar casillas ni peso, y marca el cuerpo como recogido antes de abonarlo. Un segundo intento no puede volver a pagarlo. No se convierte oro automáticamente ni se altera la penalización de muerte. Una caída al vacío mantiene el último suelo como origen recuperable. Todo esto dura la sesión; no hay persistencia en disco.

## Seguridad real

`Mapa/Pueblo/Pueblo.tscn` añade una zona reutilizable `ZonaSegura` ajustada al interior de la muralla: **X -198 a -125, Z 324 a 389, Y -8 a 32**. Incluye inicio, puestos y casa. Usa señales de `Area3D` para la música y avisos; la comprobación geométrica común también protege de cambios de posición antes del siguiente evento físico.

- El spawn rechaza la zona y un margen igual al radio físico de la especie.
- `_puede_perseguir` descarta objetivos protegidos; las bases hostil, carnívora y neutral conservan sus decisiones originales.
- Entrar en el refugio corta objetivo y ataque pendiente. Los impactos cuerpo a cuerpo y lanzamientos comprueban la protección de nuevo.
- El jugador recibe daño enemigo mediante `recibir_danio_desde`; también lo usa el proyectil, de modo que uno ya lanzado no pueda dañar dentro del refugio.
- El avance de criaturas comprueba el siguiente tramo y se detiene al cruzar el límite. No se cambian capas, máscaras, navegación horneada o excepciones de gigantes.
- El daño directo del componente, la muerte y el vacío conservan su funcionamiento. La zona no se usa para ocultar esos sistemas.

Si se mueve la muralla o el pueblo, revisar el volumen y repetir seguridad, recorrido y spawn. La seguridad no depende de la colisión de la muralla.

## Audio

`AudioMundo` es un autoload único en `project.godot`. Emplea exclusivamente los `.ogg` existentes, sin generar ni sustituir audio. Mantiene un reproductor ambiental, uno musical, uno de pasos y un conjunto fijo de 16 voces para efectos. Las recargas tienen un reproductor temporal propiedad del arma y se liberan al terminar o cambiarla. Se detienen voces al salir el jugador y se reutiliza el administrador en la siguiente escena.

| Bus | Nivel inicial | Uso |
| --- | --- | --- |
| Master | Configuración existente | Salida general |
| Music | -16 dB | Una pista principal |
| Ambient | -25 dB | Bosque permanente |
| SFX | -6 dB | Disparo, recarga, pasos y comercio |

`ajustar_volumen(bus, decibelios)` permite modificar cada bus independientemente. Las recargas tienen -5 dB adicionales y los pasos -12 dB. Los buses se crean solo si no existen; se respetan niveles previamente configurados.

`AmbienteBosque.ogg` comienza al detectar la partida y se repite dentro y fuera del pueblo sin reiniciarse al cruzar la zona. En exteriores, una bolsa mezcla las cinco `MusicaAmbiental1–5.ogg`, agota las cinco y mezcla de nuevo, evitando repetición en el límite de dos rondas. Cada canción termina completa antes de la siguiente. Dentro suena `MusicaCastillo.ogg` en bucle junto al bosque. Un único reproductor musical hace fade-out de 0.45 s, cambia la pista y hace fade-in de 0.7 s. Las transiciones rápidas cancelan el tween anterior; nunca hay dos pistas musicales superpuestas.

Los bucles se configuran en copias de `AudioStreamOggVorbis`, sin alterar los archivos ni sus ajustes de importación. El temporizador central de 0.5 s detecta inicio/fin de partida y recupera zonas tras teletransporte; no se sondea la música en cada fotograma.

Los pasos se emiten por distancia horizontal realmente recorrida después de `move_and_slide`, apoyado en suelo y con controles habilitados: 1.45 m caminando y 1.9 m corriendo. Aire, bloqueo contra un obstáculo, inmovilidad e interfaces no producen pasos. Una sola voz corta el fragmento a 0.26 s y evita acumulación. No se modifican las animaciones importadas.

Los cuatro disparos se emiten después de confirmar el disparo y consumir munición. Las recargas manual y automática suenan solo al iniciar una recarga aceptada. Cambiar de arma o morir detiene su voz; el plazo y cartuchos de la recarga siguen conservándose en sus datos, como antes. Un arma descargada, bloqueada o en espera no emite disparos.

**Confirmación del propietario:** el archivo comercial correcto es `SonidoVenta.ogg`, también para la acción originalmente denominada `SonidoMonedaAccion.ogg`. Compra, venta y recuperación monetaria reproducen una sola confirmación después del éxito; las operaciones fallidas no suenan. Los identificadores internos `venta` y `moneda` apuntan al mismo archivo.

No había un sistema musical de persecución definido para esta fase en la documentación revisada. `MusicaAlerta.ogg` queda disponible mediante `establecer_amenaza(emisor, activa)`, con referencias débiles y prioridad sobre exteriores; el refugio conserva prioridad de seguridad. No se conectan criaturas a esa API en esta fase ni se introduce sondeo adicional de IA.

## Archivos de implementación

**Nuevos:** `Personajes/OfertaComercial.gd`, `CatalogoComercial.gd`, `Comerciante.gd`, `ComercioJugador.gd`; los dos catálogos de `Personajes/Comercio/`; `Personajes/Player/ui_comercio.gd` y `ui_casa.gd`; `Estructuras/Casa/CasaFuncional.gd`; `Mapa/ZonaSegura.gd`, `Mapa/Pueblo/Pueblo.tscn`; `Sonidos/AudioMundo.gd`; `tests/fase2.gd` y sus UID generados por Godot.

**Integrados:** `Mapa/main.tscn`, `Personajes/Granjero.tscn`, `Traficante.tscn`, `Player/player.gd`, `player.tscn`, `InteraccionRecursos.gd`, `Inventario.gd`; `Objetos/ArmaFuego.gd`, `Recursos/RecursoMundo.gd` y los cuatro datos de recursos; `Enemigos/Enemigo.gd`, `EnemigoDistancia.gd`, `ProyectilEnemigo.gd`; `Mapa/CreatureSpawnManager.gd`; `project.godot`.

**Pruebas ajustadas:** `criaturas_ampliadas.gd` espera la sincronización real de navegación antes de probar la primera locomoción. `fase1_mapa.gd` conserva la salida desde el inicio, rodeando las armas físicas del suelo incorporadas el 20 de noviembre; la malla estática no las incluye y la cápsula de prueba no las empuja. No se retiran colisiones para aprobar el recorrido.

Se conservan modelos, regiones DataMap, navegación, catálogo Terrain3D, armas, colisiones y el trabajo previo del propietario. Los registros y capturas locales viven en `.godot/`, sin versionarse.

La reapertura del editor generó el temporal no versionado `addons/terrain_3d/bin/~libterrain.windows.debug.x86_64.dll~RF668c13.TMP`. Windows devolvió «Acceso denegado» al intentar retirarlo incluso con ejecución autorizada; se conserva sin cerrar el editor del propietario. La copia temporal versionada se restauró a su estado inicial y el temporal previo `~RF98584e.TMP` no se tocó. Esto no afecta a las pruebas de carga o juego registradas.

## Validación reproducible

Ejecutar desde la raíz, ajustando la ruta al Godot instalado:

```powershell
$godotFase2 = 'C:/Program Files/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe'
& $godotFase2 --headless --path . --script res://tests/fase2.gd --log-file .godot/fase2-tests.log
& $godotFase2 --path . --resolution 1280x720 --script res://tests/fase2.gd --log-file .godot/fase2-visual.log -- --capturas
```

Los resultados ejecutados se registran en [PROGRESO.md](PROGRESO.md) y [pruebas.md](pruebas.md). El motor disponible es **4.7.2 Mono**, con Jolt y Terrain3D 1.1.0. Se emplean APIs de Godot 4 compatibles con la arquitectura existente, pero **no se certifica ejecución en 4.6.1** sin disponer de ese motor. No se modifica la característica 4.7 guardada en el proyecto para aparentar esa validación.

## Recorrido manual pendiente

1. Iniciar, localizar Casa6 y usar E en su cartel; comprobar el punto al reaparecer. Visitar ambos NPC y cerrar con Escape, botón e I. Confirmar ausencia de acciones de combate al usar paneles.
2. Comprar un bate o suministros con el saldo inicial; recoger equipo de inicio si hace falta. Revisar precio, saldo, unidades y carga. Probar doble clic, saldo insuficiente, casillas llenas y 30 kg.
3. Salir por el acceso sur, comprobar la transición a exteriores y escuchar cinco canciones sucesivas; el bosque debe continuar. Combatir, recargar, recibir daño y consumir PiernaPollo.
4. Matar una criatura, apuntar al botín con E, organizarlo con I y volver perseguido. Dentro del refugio debe cesar la persecución y no debe llegar daño, incluso de proyectiles ya lanzados.
5. Vender recursos, incluido oro, elegir cantidades y comprar nuevos suministros. Solo un sonido por operación exitosa; ningún sonido de éxito al rechazarla.
6. Morir fuera con saldo y pertenencias. Regresar al cofre, recuperar armas con sus cargadores, oro y dinero físico con E; repetir intentos sobre lo ya recogido. La reserva se conserva.
7. Revisar comercio y casa a 800×600, 1280×720 y 1920×1080. Escuchar pasos quieto, caminando, corriendo, saltando y contra una pared; comparar las cuatro armas, sus cadencias, recargas y cambios de arma.
8. Reiniciar la escena varias veces y cerrar el proyecto: sin voces duplicadas. Registrar balance auditivo, comodidad, equilibrio y cualquier bloqueo con posición y especie. No hay guardado ni avance de días que deban darse por aprobados.
