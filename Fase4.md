# Fase 4 — estado actual de Caza2R

**Corte: 22 de noviembre de 2026.** Este documento distingue lo implementado de lo que todavía falta comprobar o cerrar. La descripción técnica completa está en [FASE4-MENU-GUARDADO.md](FASE4-MENU-GUARDADO.md). La fase aún no cuenta con aceptación manual completa.

## Realizado

- **Menú principal:** `Interfaz/Menu/MenuPrincipal.tscn` es la entrada del proyecto. Presenta un paisaje 3D independiente con recursos existentes, panel lateral, título Caza2R, Nueva partida, Continuar, Cargar partida, Configuración y Salir. Incluye navegación por ratón y teclado, transiciones y confirmaciones. El menú no instancia el mundo jugable ni sus criaturas.
- **Tres ranuras:** se muestran como vacías, ocupadas o dañadas, con día y fecha del guardado. Nueva partida inicia en Día 1; Continuar escoge la partida principal válida más reciente, con desempate por número de ranura. La sobrescritura y la recuperación desde respaldo piden confirmación.
- **Persistencia:** `Sesion` coordina escenas y ranura activa; `EstadoPartida.gd` prepara, valida y restaura el estado; `ArchivoRanuras.cs` escribe en `user://partidas`. El formato v1 incluye versión y SHA-256, temporal verificado y respaldo `.bak` por ranura. La lectura rechaza datos incompatibles o inválidos según las validaciones implementadas.
- **Estado restaurado:** día y estadísticas de la jornada abierta; vida, stamina y dinero; las 23 posiciones del inventario y ranura activa; armas, cargadores, reservas, recarga y cadencia pendientes; suministros iniciales ya retirados; mochilas de muerte y dinero físico recuperable. La carga usa un mundo nuevo y coloca al jugador en un punto seguro del pueblo o Casa6.
- **Regla de guardado:** guardar exige que el jugador esté vivo dentro de la zona segura. Los cadáveres, proyectiles, botín temporal y objetos sueltos del campo no se restauran. El menú comunica esa limitación; las mochilas recuperables y el dinero perdido sí se conservan.
- **Pausa y audio:** Escape pausa el árbol de escenas; la interfaz continúa activa. El reloj de armas excluye el tiempo pausado. La música se atenúa, los efectos del juego se suspenden y el audio de interfaz usa una voz reutilizada. La configuración de volumen se guarda aparte en `user://audio.cfg`.
- **Integración:** se añadieron `Caza2R.csproj` y `Caza2R.sln` para el componente C# de guardado y se adaptaron jugador, inventario, casa, sistema de días, objetos y audio a las transiciones de partida.

## Comprobaciones ya ejecutadas

| Comprobación | Resultado registrado |
| --- | --- |
| Integración de guardado, carga y estado del juego en Godot 4.6.1 Mono | 105 comprobaciones, 0 fallos |
| Reapertura del guardado en otro proceso | 38 comprobaciones, 0 fallos |
| Menú, pausa y capturas con ventana | 74 comprobaciones, 0 fallos |
| Resoluciones de las capturas | 1280 × 720, 1920 × 1080 y 2560 × 1440 |

Los registros finales están en `.godot/fase4-evidencia/aceptacion-*.log`. Las nuevas capturas están en `.godot/fase4-*.png`. Se revisaron el inicio, la pausa y las tres tarjetas ocupadas. La compilación de C# terminó con cero advertencias y cero errores. El detalle de las pruebas y sus límites está en [pruebas.md](pruebas.md).

## Falta por realizar o verificar

- Completar una **partida manual de extremo a extremo**: crear partida, comerciar, combatir, avanzar de día, guardar en pueblo, cerrar el juego, reabrirlo y comparar inventario, dinero, vida, stamina, armas y munición. También revisar visualmente y escuchar el menú y la pausa durante juego real.

**Cierre técnico del 22 de noviembre.** Se verificó el rechazo de dos contenidos con huella correcta, una raíz de tipo incorrecto y un diccionario truncado. En ambos casos siguieron disponibles la sesión y el respaldo. El cierre de audio usa tiempo real incluso con FPS fijos. Combate pasó 41/41 y fase 3 pasó 165/165 en su ejecución normal. Queda pendiente la aceptación humana. La exportación y el ensayo prolongado de equilibrio corresponden a fase 5.
