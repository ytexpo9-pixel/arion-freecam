# Arion Freecam v8.4.0

## Validación de v8.4.0

No se ejecutó en Roblox ni en Delta. Se intentó `texlua tests/mock.lua`; el mock histórico de v8.0 no pudo inicializar v8.4 porque no define `workspace.DescendantAdded` (error en línea 57). Por tanto, esta ejecución no valida el comportamiento del shading. La validación en Delta móvil y PC sigue pendiente.

El cambio se revisó estáticamente: la sincronización recorre las piezas cargadas en una única ejecución, no conecta una cola a Heartbeat y no modifica `BasePart.Color`. La aplicación a escenas grandes puede pausar el cliente mientras termina.

## Histórico de v8.2.0

Versión sin pruebas de ejecución. Pendiente en Delta y en simulación. Revisar los tres acabados en móvil y PC con intensidad 0%, 50% y 100%, el contador de capas, la restauración del aspecto al cerrar, la carga de perfiles v8.1, la orientación de pantalla y el coste del seguimiento de capas. El registro de tests es histórico.

## Histórico de v8.1.0

Revisión de código sobre c3eae51. El seguimiento automático ya salía antes del movimiento libre. Los saltos de rumbo al frenar y varias correcciones de colisión eran causas posibles de vibración. Se filtran los movimientos y se limita el giro. Se añadieron una copia independiente para RESET, controles separados, recubrimientos de vidrio y contadores.

Pendiente de ejecución en esta versión. Comprobar RESET dos veces, cambio intermedio y UNDO general, historial por pasos, restauración de capas al cerrar y rendimiento en móvil. Comparar arranque desde Cámara Pro y desde Dron urbano con el mismo vehículo, curvas, frenadas y paredes. La validación en Delta sigue pendiente.

## Histórico de v8.0.0


Base v7.2.4 en 8eb59a2702543438e516ab8271e080eda6e89cfd. La documentación v7.0 mencionaba pruebas ausentes. El nuevo mock carga el script completo y añade un retorno de variables locales en memoria. Ejecutado con texlua desde la raíz. [Resultados](tests/resultado_mock.log).

Se completaron 39 comprobaciones. Incluyen eventos táctiles, tres tamaños de pantalla, historial, perfiles, seguimiento, ruta, mochila, brillo y limpieza. El mock usa vectores y transformaciones simplificadas, eventos manuales y almacenamiento en memoria con un sustituto del códec JSON. El obstáculo es un resultado de colisión prefijado. Las comprobaciones de tamaño evalúan los límites del panel principal.

Pendiente en Delta móvil y PC

- Comprobar carga remota, permisos de mochila, persistencia entre ejecuciones y archivos dañados reales.
- Medir tiempo para elegir perfil, legibilidad, gestos simultáneos, zonas seguras, rotación y recuperación en toma limpia.
- Probar vehículos con chasis distintos, curvas, pérdida de objetivo, encuadre lateral, túneles y reproducción entre edificios.
- Comparar materiales, FPS, batería y memoria con ambos presupuestos. Revisar HUD dinámico, personajes nuevos y cambios de cámara durante respawn.
- Confirmar iluminación, seguimiento de jugadores, zoom, restauración al salir y ausencia de interferencias del juego. No se ha ejecutado en Roblox ni Delta.

