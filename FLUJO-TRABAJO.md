# Flujo de trabajo — Caza2R

Para la versión 1.0, el propietario dio por aprobada la aceptación humana. Las listas y los resultados anteriores conservan su fecha.

## Validación pendiente antes de la fase 5

- [ ] Recorrer pueblo, bosque y límites de peligro, incluyendo cruces durante el desvanecimiento.
- [ ] Revisar desde el editor la interacción E con caballo y granjero desde ambos lados del puesto.
- [ ] Evaluar legibilidad nocturna, sombras, niebla distante y estética en Forward Plus durante un ciclo completo.
- [ ] Revisar apariciones en la periferia de la cámara y medir tiempos de fotograma durante recorridos largos.


Actualización de rendimiento del 21 de noviembre: objetivo de **60 criaturas**, generación más repartida, percepción/rutas reutilizadas y culling visual sin retirar colisiones. Audio protegido contra administradores o voces musicales duplicados; AmbienteBosque continúa junto a una sola pista. Clips configurados aislados sin copiar todo el catálogo de animaciones. Resultados ejecutados y medición posterior en [PROGRESO.md](PROGRESO.md). Las cifras anteriores conservan su fecha.

**Revisión del 22 de noviembre de 2026.** La fase 4 alcanzó el cierre técnico en Godot 4.6.1 Mono. Queda la aceptación humana del ciclo de juego, incluida la escucha al pasar del menú al mundo y a la pausa. [Estado de fase 4](Fase4.md) · [Pruebas](pruebas.md)

El calendario original del 8 de octubre al 18 de noviembre queda como referencia histórica, no como una fecha de beta confirmada. La prioridad dedicada al mapa cambió el orden del desarrollo: parte del antiguo sprint 4 avanzó antes de terminar la economía del sprint 3. Las fases siguientes se cierran por entregas verificables; no se asignan nuevas fechas sin estimar el trabajo pendiente.

## Objetivo de la beta

Completar el ciclo **iniciar o cargar → salir del pueblo → cazar → recoger → volver → vender/comprar → descansar → consultar el resumen → repetir**.

Ya se puede combatir, recoger recursos, administrar 23 casillas y 30 kg, consumir PiernaPollo y recuperar pertenencias tras morir. Comercio, tres zonas de peligro, reposición/renovación de encuentros y descanso con resumen diario están implementados. La carga tras cerrar el proceso está verificada en Godot 4.6.1 .NET. Falta la aceptación humana del ciclo completo.

Mantener un jugador y el mapa continuo actual. Bate, katana y pistola, araña, venado, Triceratops y Rex permiten validar la arquitectura existente. Los nuevos modelos de armas pueden integrarse después de cerrar el ciclo; el arco y el resto del catálogo no son requisitos para la primera beta. Multijugador, fabricación compleja, construcción, domesticación y mundo procedural quedan fuera de este alcance.

## Estado real y evidencia

| Área | Estado al revisar | Siguiente cierre |
| --- | --- | --- |
| Movimiento, vida, stamina, armas y botín | Implementados; regresiones actuales aprobadas en PROGRESO.md | Ajustar equilibrio con el ciclo económico. |
| Inventario, peso, cofre de muerte y curación | Implementados; recorrido actual 28/28 | Partida manual de recogida, carga, muerte y recuperación. |
| Terrain3D y composición del mapa | Fase 1 cerrada: relieve, colisiones, rutas, capturas y rendimiento comprobados | Mantener pruebas al modificar el mapa. |
| Colisiones de vegetación y rocas | Verificadas 68/68; 5,828 formas y 911 cuerpos | Mantener pruebas al editar obstáculos. |
| Pueblo y personajes | NPC comerciales, casa/checkpoint y zona segura implementados | Partida manual y equilibrio del ciclo. |
| Navegación y apariciones | Mallas sobre terreno/obstáculos y tres zonas con renovación gradual | Aceptación manual de recorridos y dificultad. |
| Economía | Catálogos y transacciones atómicas; 135/135 en batería integrada | Aceptación manual y equilibrio de precios. |
| Días y descanso | Implementados con resumen por eventos y renovación gradual | Aceptación manual de dos días y equilibrio de zonas. |
| Menú completo y guardado | Implementados y probados en 4.6.1 .NET | Aceptación manual y beta exportada. |
| Beta exportada | Sin validación registrada | Rendimiento medido, exportación y sesión completa. |

Los resultados anteriores de otros sistemas conservan sus fechas. No equivalen a una nueva ejecución de toda la batería sobre Terrain3D. Véanse [PROGRESO.md](PROGRESO.md), [pruebas.md](pruebas.md) y [COLISIONES-TERRAIN3D.md](COLISIONES-TERRAIN3D.md).

## Organización que debe conservar el trabajo siguiente

- `Interfaz/Menu/MenuPrincipal.tscn` abre el juego. `Mapa/main.tscn` instancia jugador, criaturas, objetos, personajes y `Estructuras/Mapa/Mapa.tscn`.
- `Estructuras/Mapa/Mapa.tscn`: terreno, entorno, luz, pueblo y generador de colisiones de instancias.
- `Estructuras/Mapa/DataMap/`: 16 regiones binarias de Terrain3D. Son contenido del mapa, no caché descartable.
- `Estructuras/Mapa/TerrainAssets.tres`: catálogo de 15 meshes y seis superficies. Los IDs enlazan las instancias persistidas; conservar su correspondencia al editar.
- `Estructuras/Edificios/`: 17 escenas reutilizables de estructuras; `Estructuras/Naturaleza/`: escenas de vegetación y rocas. La tienda está ahora en `Estructuras/Edificios/tienda.tscn`.
- `Personajes/Granjero.tscn` y `Personajes/Traficante.tscn`: cuerpos estáticos con área de proximidad, script comercial y catálogos integrados en fase 2.
- `addons/terrain_3d/` y `demo/`: complemento Terrain3D 1.1.0 y sus ejemplos. Los ejemplos, incluidos scripts C#, no son sistemas propios de la partida.

Conservar las bases reutilizables: `ItemData`/`ItemMundo`, `ArmaBlanca`, `ArmaFuego`, `Consumible`, `Inventario`, `EstadisticasVitales` y `Enemigo`. Modelos, iconos, pesos y estadísticas van en datos; una conducta nueva justifica una clase derivada. Las futuras interfaces comerciales deben usar `player.abrir_interfaz()` y `cerrar_interfaz()`.

`Inventario` es la única fuente de pertenencias: índices 0–2 de barra y 3–22 de mochila. Modificar mediante su API; `items` y `barra_herramientas` son vistas de lectura. Cada unidad ocupa una casilla, sin pilas. Armas y consumibles admiten barra; recursos solo mochila. Capacidad 30 kg; velocidad normal hasta 24 y penalización lineal hasta quedar inmóvil a 30. La mano representa la unidad equipada sin duplicarla. Las reservas de munición son 15/200/30/40 desde fase 3, comienzan vacías y no ocupan casillas ni pesan.

## Fase 1 — integración del mapa terminada

**Cerrada el 13 de noviembre de 2026. Siguiente trabajo: fase 2.**

- [x] Terrain3D, catálogo y pueblo construidos; personajes y escenas naturales preparados.
- [x] Relieve creado por el propietario, conservado y verificado mediante rango de alturas.
- [x] Caja plana de 1000 × 1000 eliminada por el propietario; main ya no contiene esa forma.
- [x] Colisiones de instancias actualizadas y verificadas, incluido cactus: 68/68.
- [x] Colisión completa del suelo de Terrain3D para criaturas y objetos lejos de la cámara.
- [x] Navegación horneada sobre relieve, edificios y obstáculos; componente conectado al pueblo, rutas largas con presupuesto de búsqueda suficiente y ataque corregido para pendientes.
- [x] Inicio y reaparición en el pueblo, mirando a los suministros y salida; cuatro cajas y cuatro objetos iniciales a menos de 9 m.
- [x] Apariciones ajustadas al suelo; Rex usa sus 55 de daño y visión a altura adecuada.
- [x] Una sola luz direccional; capturas revisadas de pueblo, bosque y transición nieve/arena.
- [x] Rutas de ida/regreso, recorrido físico por la salida, botín/cofre en pendiente y vacío: 33/33; criaturas físicas: 27/27; inventario: 87/87; recorrido de consumible: 28/28.
- [x] Rendimiento medido con renderizado: Ryzen 7 5800X, RTX 3080, D3D12/Forward Plus, 1152 × 720. Tres vistas: medias 164–167 FPS, p95 de fotograma 15.1–15.3 ms, monitor de física 10.5–15.5 ms y memoria estática del motor 245.4–245.6 MiB.

**Entrega:** mapa integrado para comenzar la economía. Cierre detallado y regresiones en [PROGRESO.md](PROGRESO.md). La validación combina simulaciones físicas y revisión de capturas; no se afirma haber completado una partida humana de 30–45 minutos. La beta exportada y pruebas prolongadas conservan su fase propia.

**Mantenimiento:** ejecutar `tests/preparar_navegacion.gd` después de cambiar terreno, edificios o colisiones de instancias; conservar y versionar `Estructuras/Mapa/Navegacion.res`. Después ejecutar `terrain_colisiones`, `fase1_mapa` y `criaturas_fisica`. La generación es offline, no al iniciar cada partida. El radio de navegación común es 1 m; ampliar una criatura o estrechar un paso requiere volver a probar su paso físico, especialmente en dinosaurios grandes.

## Fase 2 — pueblo funcional y economía

- [x] Añadir interacción a los personajes existentes y abrir sus paneles mediante la API del jugador.
- [x] Definir dos catálogos sencillos: armas/munición y suministros/compra de botín. Asociarlos a puestos o personajes ya colocados, sin exigir más edificios.
- [x] Validar saldo, precio, casilla compatible y peso antes de confirmar cada compra. Una operación fallida conserva dinero y objetos; una exitosa se aplica una sola vez.
- [x] Vender recursos y distinguir el oro como objeto del dinero del jugador. Recuperar el dinero físico perdido por su importe exacto mediante mira/E.
- [x] Definir una casa funcional y una zona segura: la muralla por sí sola no garantiza seguridad frente a la IA.
- [ ] Completar una salida manual con combate, recogida, carga, curación, muerte y recuperación; revisar la legibilidad de los paneles a varias resoluciones.

**Entrega implementada:** vender botín, comprar suministros y volver a salir. Saldo insuficiente, mochila llena, exceso de peso y clics repetidos verificados automáticamente. Audio ambiental y efectos incorporados; detalles en FASE2-ECONOMIA-AUDIO.md. **Cierre manual pendiente:** completar la salida solicitada, escuchar el balance y aceptar comodidad/equilibrio. Casa6 fija reaparición; dormir y días permanecen en fase 3.

## Fase 3 — encuentros, descanso y días

Actualización del 21 de noviembre: ampliado el spawner existente de **60** criaturas con tres zonas, pesos y renovación por generación deseada. Descanso y estadísticas diarias integrados sin reiniciar el mapa. Véase [FASE3-ENCUENTROS-DIAS.md](FASE3-ENCUENTROS-DIAS.md).

- [x] Zonas de aparición con presupuesto total 60, separación física, exclusión del pueblo y obstáculos y validación sobre el terreno real.
- [x] Tres zonas configuradas, encuentros generados y rutas de ida/regreso/locales verificadas en simulación. Aceptación humana de recorridos y dificultad pendiente.
- [x] Día 1 inicial; dormir en Casa6 cierra el día y muestra bajas, recursos, ingresos, gastos, recuperación monetaria y nuevo contador.
- [x] Renovación gradual con población acotada, sin duplicar recompensas ni borrar mochilas o botín.
- [x] Activación 100/110 m, cadáveres temporales y limpieza de proyectiles; paneles ocultos y armas del suelo sin consultas innecesarias. Pertenencias persistentes se conservan durante la sesión, sin caducidad inventada.
- [ ] Aceptar manualmente dos días completos, equilibrio, escucha y sesión prolongada con combate en las tres zonas.

**Entrega:** completar dos días con resumen correcto, pueblo seguro y encuentros renovados. Iluminación dinámica día/noche es secundaria frente al avance funcional del día.

## Fase 4 — menú y guardado

- [x] Menú principal 3D, tres ranuras con metadatos, mezcla de audio y menú Escape con pausa global.
- [x] Guardar en `user://` con versión de formato e IDs estables: día, saldo, vida/stamina, contenido y posiciones del inventario, slot activo, cargadores, recargas pendientes y reservas.
- [x] Guardado en casa/pueblo y restauración segura. Se conservan mochilas y dinero recuperable. La interfaz explica la renovación del campo.
- [x] Evitar que cargar repita resúmenes o recompensas; usar escritura temporal, reemplazo y copia de respaldo. Un archivo dañado debe producir un mensaje y permitir continuar.
- [x] Rechazar contenido Variant malformado con huella válida, verificar la reapertura en otro proceso y revisar el cierre de audio.
- [ ] Aceptación humana del recorrido de comercio, combate, descanso, guardado en el pueblo y reapertura, con comparación del estado y escucha del menú y la pausa.

**Entrega:** crear tres partidas independientes, cerrar, recuperar cada una sin duplicaciones y manejar una ranura dañada. La persistencia de Terrain3D es contenido del proyecto; no sustituye al guardado del progreso del jugador.

## Fase 5 — estabilización y entrega de beta

- [ ] Congelar funciones nuevas y resolver bloqueos del ciclo completo.
- [ ] Ajustar daño, stamina, carga, botín, precios y encuentros con partidas reales; integrar armas adicionales solo si no retrasa este cierre.
- [ ] Comprobar HUD, controles y objetivo inicial con otra persona que no conozca el proyecto.
- [ ] Preparar exportación Windows, incluir las bibliotecas necesarias de Terrain3D y revisar licencias de los modelos/texturas. Existe licencia del complemento; no se ha acreditado la de todos los assets.
- [ ] Probar la exportación fuera del editor y una sesión de 30–45 minutos con al menos tres días, compras, muerte y carga de partida.

**Entrega:** beta exportada que permite iniciar/cargar, cazar, comerciar, descansar y continuar sin bloqueos ni pérdida de progreso.

## Cómo validar cada cambio

Usar Godot compatible con el proyecto y Terrain3D instalado. En esta revisión se utilizó **Godot 4.7.2 Mono**. Ajustar la ruta local cuando cambie:

```powershell
$godotCaza = 'C:/Users/prisp/OneDrive/Documentos/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe'
& $godotCaza --headless --path . --script res://tests/terrain_colisiones.gd --log-file .godot/terrain-tests.log
& $godotCaza --headless --path . --script res://tests/sprint3_recorrido.gd --log-file .godot/recorrido-tests.log
& $godotCaza --headless --path . --quit-after 180 --log-file .godot/main-startup.log
```

Ejecutar las pruebas que cubran el sistema modificado. Para inventario: `tests/inventario.gd` y recorrido; para armas/vida: `sprint1`, `vitales`, `combate`, `pistola`; para criaturas: `enemigos`, `criaturas`, `criaturas_fisica` y `sprint2_cierre`. Revisar las expectativas que dependen del suelo plano o posiciones antiguas, sin eliminar comprobaciones de comportamiento para obtener un resultado verde.

Tras modificar terreno, catálogo o colisiones, ejecutar `terrain_colisiones`, arrancar main y revisar una partida con el renderizado habitual Forward Plus/D3D12. Para la prueba aislada del ratón en inventario se usó históricamente OpenGL Compatibility; eso no acredita el aspecto ni rendimiento de Terrain3D. Si se cambian instancias durante una partida, llamar a `generate_instance_collisions()` después; el generador no las sondea por fotograma.

Registrar fecha, versión, comprobaciones, fallos y límites en PROGRESO.md/pruebas.md. Conservar las regiones, UID y trabajo existente del propietario. Fases 3 y 4 implementadas. Siguiente cierre pendiente de aceptación manual del ciclo y estabilización de la beta. Mantener navegación y pruebas al editar el contenido.
