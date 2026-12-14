# Arion Freecam v8.0.0

Cámara local para Roblox en móvil y PC. Rama de evaluación `arion-v8`. La captura de video corresponde al grabador del dispositivo.

## Inicio

En Delta ejecuta el contenido de [Arion_Loader.lua](Arion_Loader.lua). Descarga el script de esta rama. El enlace de main sigue en la versión previa. Si falla, usa [el diagnóstico](Arion_Loader_Diagnostico.lua) y comprueba que aparezca AR. La instalación real en Delta está pendiente.

1. Toca el círculo AR para abrir PRO. Arrastra el círculo o la cabecera para recolocarlos. El botón − minimiza y X termina la sesión.
2. Elige Cámara Pro para activar la cámara con suavizado máximo, FOV flotante de 70°, menú cerrado al 85% de opacidad al reabrir, HUD y mochila ocultos. AR queda disponible.
3. Abre AR y usa las flechas inferiores para deshacer y rehacer hasta 40 acciones. GUI contiene RESET general. Otro RESET sin cambios conserva el historial. Una edición tras deshacer descarta los pasos futuros.
4. En PRO, Toma limpia oculta la interfaz y los controles visibles. Pulsa F8 o toca dos veces la esquina superior izquierda para volver. Las zonas táctiles transparentes siguen funcionando.

## Controles

| Sección | Uso |
| --- | --- |
| PRO | Desplázate hasta Mis perfiles. Escribe un nombre único y pulsa Guardar nuevo. Toca la fila con el nombre para recorrer los guardados. Aplica, actualiza, renombra, duplica con nombre nuevo o confirma dos veces la eliminación. |
| MOV | Ajusta velocidad, sensibilidad, suavidad y campo visual. Toca una fila y desliza. Usa WASD, Q/E y botón derecho, o joystick, SUBIR/BAJAR y arrastre táctil. |
| CINE | Activa el mando de desplazamiento y zoom. Guarda tres marcas de posición y orientación. Activa tercios, centro o márgenes, o nivela la vista libre. |
| DRON | Elige Dron urbano en PRO. Pulsa Tocar vehículo y toca una pieza del vehículo. El selector busca un asiento o raíz física. Si falla, usa Elegir pieza manualmente. Abre AR para cancelar. Cambia de plano y encuadre con pulsaciones sucesivas. Soltar devuelve el control. |
| LUZ | Ajusta exposición y oscuridad o restaura la luz. |
| SHADING | Elige acabado, intensidad, grupos y ahorro móvil. |
| LOCK | Selecciona jugador, parte del cuerpo y seguimiento. Suelta el dron antes de usarlo. |
| GUI | Alterna la barra rápida, opacidades, FOV flotante y modos de interfaz. Alterna Todas las interfaces para elegir una ScreenGui del juego y usa Ocultar interfaces. Inventario controla la mochila estándar de Roblox. |

### Rutas y seguimiento

En DRON ajusta radio, altura, velocidad angular y respuesta. El seguimiento usa la velocidad de la pieza para anticipar el encuadre. En reposo usa su orientación. El horizonte se mantiene nivelado. Para una ruta, suelta el objetivo, coloca la cámara y añade al menos dos puntos. Ajusta duración, multiplicador y curva. Reproduce, pausa, continúa o detén la pasada. La interpolación suaviza cada tramo. El control de obstáculos limita el desplazamiento con un barrido de esfera y puede truncar una toma. No garantiza atravesar un recorrido completo ni resolver un inicio dentro de una pared.

### Datos y límites

Hasta 32 perfiles de 32 bytes de nombre. Se guarda configuración, sin objetivos, posiciones de cámara, rutas, marcas ni referencias de servidor. Con readfile, isfile y writefile compatibles se utiliza Arion_profiles_v8.json (esquema 1). Si falla la carga, el archivo queda intacto y los cambios permanecen en la sesión. Los inventarios propios del juego pueden compartir interfaz con otros controles. El juego puede volver a activar su HUD.

El brillo simula vidrio con reflectancia y caramelo con un tinte cálido. Prioriza personajes. El suelo se estima por la forma y orientación de piezas planas. Se omiten Terrain nativo, mallas con SurfaceAppearance y materiales fuera de Plastic, SmoothPlastic, Glass y Metal. El motor puede ignorar reflejos. Sin trazado de rayos. El modo ahorro limita a 100 piezas en 42 studs cada 0,9 s frente a 400 en 100 studs cada 0,4 s. Los cambios se restauran al salir del radio, apagar o cerrar.

## Verificación

Desde la raíz ejecuta `texlua tests/mock.lua` y `sha256sum -c MANIFIESTO_SHA256.txt`. Consulta [el informe](INFORME_PRUEBAS.md) para conocer las limitaciones.
