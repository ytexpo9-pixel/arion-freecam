# Arion Cam 9.0.0 RC1

Cámara cinematográfica local para móvil y PC. Esta versión candidata mantiene la toma durante el ciclo de vida del avatar. Usa el grabador del dispositivo para capturar el vídeo.

## Instalación y recuperación

En una experiencia propia o autorizada, crea un LocalScript en `StarterPlayer > StarterPlayerScripts`, pega el contenido completo de [Arion_Freecam.lua](Arion_Freecam.lua) y pulsa Play. Esa ubicación permite que el script sobreviva a la sustitución del avatar. Evita StarterCharacterScripts. En Studio los perfiles duran la sesión.

Los dos cargadores heredados apuntan a la rama de evaluación `arion-v9-rc1`. Dependen de un entorno externo con acceso HTTP y compilación de código. El cliente estándar usa el LocalScript. Revisa el código antes de ejecutarlo. La rama puede cambiar.

Pulsa **AR → PRO → Cámara Pro**. Si otro controlador devuelve la cámara al avatar, prueba **GUI → Compatibilidad · cámara tardía**. El cambio se aplica durante la sesión y se conserva al cambiar de perfil. La prioridad normal es Camera + 1. La opción tardía usa Last. Cada fotograma parte de la pose privada de Arion. Una escritura posterior o de igual prioridad aún puede imponerse. Desactiva la cámara durante escenas obligatorias. Arion no deshabilita scripts ni cambia archivos del juego.

- El joystick mueve la cámara. Arrastra la escena para girar y usa SUBIR y BAJAR. En PC, WASD, Q/E y botón derecho.
- Un doble toque arriba a la izquierda recupera el menú invisible. En PC usa F8. El botón de encendido devuelve la cámara. X cierra la sesión y restaura los efectos.
- Si desaparece CurrentCamera, la toma queda en espera. Al recibir una nueva cámara, Arion conserva su encuadre. Si el juego destruye el script o su interfaz, o teletransporta a otro servidor, habrá que iniciar otra sesión.

## Preparar una toma sin abrir el menú

1. Guarda hasta cuatro ajustes en PRO con nombres distintos. P1–P4 corresponden a los primeros cuatro de los 32 perfiles guardados. El orden cambia al eliminar uno. Cámara Pro y Dron urbano siguen disponibles aparte.
2. Activa **GUI → Atajos de toma**. Ajusta altura, escala y opacidad. Cierra el panel y familiarízate con la fila. Los cuatro círculos de la izquierda cambian ajustes. ◎ selecciona el siguiente jugador disponible por nombre y × libera el seguimiento o la ruta. Mantener ◎ más de 0,55 s también libera el objetivo. En PC usa 1–4, L y K.
3. En **PRO → Toma limpia** los seis botones siguen en el mismo lugar y se vuelven transparentes. La viñeta y el enfoque permanecen. El cambio rápido mantiene la visibilidad, la pose y la automatización activa. El ajuste Lock se aplica al objetivo elegido si existe y no hay otra automatización.
4. RESET restablece la sesión. UNDO recupera la copia previa al reset. Deshacer y Rehacer recorren hasta 40 acciones. Con almacenamiento compatible, la versión 9 importa los perfiles v8 y guarda por separado. Un archivo v9 inválido se conserva sin sobrescribirlo.

## Movimiento y efectos

- En LOCK elige un jugador. En DRON puedes seguirlo, tocar un vehículo o seleccionar una pieza. Configura radio, altura, anticipación, respuesta, plano, órbita, tercios y obstáculos. El director recorre cuatro planos en orden normal o inverso. Permite fijar el plano actual.
- En DRON añade dos o más puntos, ajusta duración, curva y bucle antes de reproducir. Se puede reemplazar el último punto. Una entrada manual de movimiento o giro interrumpe la automatización incluso en pausa.
- CINE incorpora gran angular, dolly zoom sobre Lock, respiración y FOV dinámico. La perspectiva amplia aproxima el ojo de pez. SHADING incluye viñeta por gradientes, foco automático o manual, reflejos y Ultra Vision con contornos ocluidos. Los acabados varían la reflectancia y conservan color y material. Algunas superficies apenas reflejan.
- La calidad adaptativa reduce el trabajo de sombreado y los contornos según los tiempos de fotograma. El panel indica FPS, p95, p99 y calidad Q0–Q2. No cambia la resolución ni genera fotogramas.

[Informe de verificación](QA_v9.txt) · [Cambios](CHANGELOG_v9.txt)
