# Arion Freecam v8.0.0 · Verificación

Base v7.2.4 en 8eb59a2702543438e516ab8271e080eda6e89cfd. La documentación v7.0 mencionaba pruebas ausentes. El nuevo mock carga el script completo y añade un retorno de variables locales en memoria. Ejecutado con texlua desde la raíz. [Resultados](tests/resultado_mock.log).

Se completaron 39 comprobaciones. Incluyen eventos táctiles, tres tamaños de pantalla, historial, perfiles, seguimiento, ruta, mochila, brillo y limpieza. El mock usa vectores y transformaciones simplificadas, eventos manuales y almacenamiento en memoria con un sustituto del códec JSON. El obstáculo es un resultado de colisión prefijado. Las comprobaciones de tamaño evalúan los límites del panel principal.

Pendiente en Delta móvil y PC

- Comprobar carga remota, permisos de mochila, persistencia entre ejecuciones y archivos dañados reales.
- Medir tiempo para elegir perfil, legibilidad, gestos simultáneos, zonas seguras, rotación y recuperación en toma limpia.
- Probar vehículos con chasis distintos, curvas, pérdida de objetivo, encuadre lateral, túneles y reproducción entre edificios.
- Comparar materiales, FPS, batería y memoria con ambos presupuestos. Revisar HUD dinámico, personajes nuevos y cambios de cámara durante respawn.
- Confirmar iluminación, seguimiento de jugadores, zoom, restauración al salir y ausencia de interferencias del juego. No se ha ejecutado en Roblox ni Delta.
