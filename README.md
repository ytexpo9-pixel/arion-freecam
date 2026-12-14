# Arion Freecam v8.4.0

Cámara local para Roblox en móvil y PC. Rama de evaluación `arion-v8`. La captura de video corresponde al grabador del dispositivo.

## Inicio

En Delta ejecuta el contenido de [Arion_Loader.lua](Arion_Loader.lua). Descarga el script de esta rama. El enlace de main sigue en la versión previa. Si falla, usa [el diagnóstico](Arion_Loader_Diagnostico.lua) y comprueba que aparezca AR. La instalación real en Delta está pendiente.

1. Toca el círculo AR para abrir PRO. Arrastra el círculo o la cabecera para recolocarlos. El botón − minimiza y X termina la sesión.
2. Elige Cámara Pro para activar la cámara con suavizado máximo, FOV flotante de 70°, menú cerrado al 85% de opacidad al reabrir, HUD y mochila ocultos. AR queda disponible.
3. En el pie del panel, Deshacer y Rehacer recorren hasta 40 pasos. RESET restablece cámara, perfiles activos, seguimiento, zoom, luz, controles, brillo y visibilidad. UNDO recupera el estado anterior al último RESET aunque hayas cambiado ajustes después. Pulsar RESET dos veces seguidas conserva la copia. Los perfiles guardados, rutas y marcas sobreviven al reset. Una edición nueva descarta los pasos futuros.
4. En PRO, Toma limpia oculta la interfaz y los controles visibles. Pulsa F8 o toca dos veces la esquina superior izquierda para volver. Las zonas táctiles transparentes siguen funcionando.

## Controles

| Sección | Uso |
| --- | --- |
| PRO | Desplázate hasta Mis perfiles. Escribe un nombre único y pulsa Guardar nuevo. Toca la fila con el nombre para recorrer los guardados. Aplica, actualiza, renombra, duplica con nombre nuevo o confirma dos veces la eliminación. |
| MOV | Ajusta velocidad, sensibilidad, suavidad y campo visual. Toca una fila y desliza. Usa WASD, Q/E y botón derecho, o joystick, SUBIR/BAJAR y arrastre táctil. |
| CINE | Activa el mando de desplazamiento y zoom. Guarda tres marcas de posición y orientación. Activa tercios, centro o márgenes, o nivela la vista libre. |
| DRON | Elige Dron urbano en PRO. Pulsa Tocar vehículo y toca una pieza del vehículo. El selector busca un asiento o raíz física. Si falla, usa Elegir pieza manualmente. Abre AR para cancelar. Cambia de plano y encuadre con pulsaciones sucesivas. Soltar devuelve el control. |
| LUZ | Ajusta exposición y oscuridad o restaura la luz. |
| SHADING | Activa Personaje o Bloques y elige un acabado e intensidad para cada grupo. |
| LOCK | Selecciona jugador, parte del cuerpo y seguimiento. Suelta el dron antes de usarlo. |
| GUI | Alterna la barra rápida, opacidades, FOV flotante y modos de interfaz. Alterna Todas las interfaces para elegir una ScreenGui del juego y usa Ocultar interfaces. Inventario controla la mochila estándar de Roblox. |

### Rutas y seguimiento

En DRON ajusta radio, altura, velocidad angular y respuesta. El seguimiento exclusivo filtra posición, velocidad y rumbo. Conserva la última dirección a baja velocidad y limita el giro. En seguimiento un único barrido entre el objetivo y la cámara acorta el brazo ante una pared. Para iniciar en reposo se usa la orientación de la pieza. El horizonte se mantiene nivelado. Para una ruta, suelta el objetivo, coloca la cámara y añade al menos dos puntos. Ajusta duración, multiplicador y curva. Reproduce, pausa, continúa o detén la pasada. La interpolación suaviza cada tramo. El control de obstáculos limita el desplazamiento con un barrido de esfera y puede truncar una toma. No garantiza atravesar un recorrido completo ni resolver un inicio dentro de una pared.

### Datos y límites

Hasta 32 perfiles de 32 bytes de nombre. Se guarda configuración, sin objetivos, posiciones de cámara, rutas, marcas ni referencias de servidor. Con readfile, isfile y writefile compatibles se utiliza Arion_profiles_v8.json (esquema 1). Si falla la carga, el archivo queda intacto y los cambios permanecen en la sesión. Los inventarios propios del juego pueden compartir interfaz con otros controles. El juego puede volver a activar su HUD.

En SHADING activa **Personaje** para los modelos con Humanoid y **Bloques** para las otras piezas del mapa, incluido el suelo construido con piezas. Cada grupo tiene su propio selector de Vidrio, Aceite o Caramelo y ajuste de intensidad. Los contadores muestran las piezas procesadas hasta ese momento.

Arion sustituye el material en el cliente y guarda el material, variante, color y reflectancia originales de cada pieza. Vidrio y Caramelo usan Glass; Aceite usa SmoothPlastic con reflectancia alta. El color original se conserva sin tintes. También conserva transparencia y propiedades físicas. Con intensidad cero se restaura el material original.

La activación completa ocurre en una pasada síncrona. En mapas muy grandes, recorrer y cambiar todas las piezas puede causar una pausa breve del cliente. Las piezas que aparecen después se procesan de inmediato. Terrain nativo queda fuera, y las texturas de mallas pueden seguir dominando el aspecto. El brillo depende de la calidad gráfica, la iluminación y los materiales que use el juego.

## Verificación

El mock de 39 comprobaciones corresponde a v8.0.0 y no es compatible con esta revisión: `texlua tests/mock.lua` falla al inicializar porque falta `workspace.DescendantAdded`. No se considera una prueba de v8.4.0. La validación en Delta está pendiente; consulta el [informe](INFORME_PRUEBAS.md). El manifiesto se consulta con `sha256sum -c MANIFIESTO_SHA256.txt`.

