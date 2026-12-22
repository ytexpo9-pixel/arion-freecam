# Arion Cam 9.0.4 RC5

Cámara cinematográfica local para móvil y PC. Esta versión candidata mantiene la toma durante el ciclo de vida del avatar. Usa el grabador del dispositivo para capturar el vídeo.

## Instalación y recuperación

En una experiencia propia o autorizada, crea un LocalScript en `StarterPlayer > StarterPlayerScripts`, pega el contenido completo de [Arion_Freecam.lua](Arion_Freecam.lua) y pulsa Play. Esa ubicación permite que el script sobreviva a la sustitución del avatar. Evita StarterCharacterScripts. En Studio los perfiles duran la sesión.

Los cargadores de esta rama apuntan a `arion-v9-rc5-testing`. Dependen de un entorno externo con acceso HTTP y compilación de código. El cliente estándar usa el LocalScript. Revisa el código antes de ejecutarlo. La rama puede cambiar.

Pulsa **AR → PRO → Cámara Pro**. Si otro controlador devuelve la cámara al avatar, prueba **GUI → Compatibilidad · cámara tardía**. El cambio se aplica durante la sesión y se conserva al cambiar de perfil. La prioridad normal es Camera + 1. La opción tardía usa Last. Cada fotograma parte de la pose privada de Arion. Una escritura posterior o de igual prioridad aún puede imponerse. Desactiva la cámara durante escenas obligatorias. Arion no deshabilita scripts ni cambia archivos del juego.

- El joystick mueve la cámara. Arrastra la escena para girar y usa SUBIR y BAJAR. En PC, WASD, Q/E y botón derecho.
- Un doble toque arriba a la izquierda recupera el menú invisible. En PC usa F8. El botón de encendido devuelve la cámara. X cierra la sesión y restaura los efectos.
- Si desaparece CurrentCamera, la toma queda en espera. Al recibir una nueva cámara, Arion conserva su encuadre. Si el juego destruye el script o su interfaz, o teletransporta a otro servidor, habrá que iniciar otra sesión.

## Pantalla adaptable, FOV preciso y Shading general

- **Un solo Shading general:** un interruptor y una intensidad para escenario y jugadores. Ya no existen las variantes Vidrio, Aceite o Caramelo. El acabado de bloques conserva la reflectancia base de RC2; para los avatares se aplican brillos moderados según parte corporal/accesorio, sin sustituir color, Material, MaterialVariant ni texturas. Esto se ve solo en el cliente.
- **Todos los personajes:** se procesa cada avatar cargado, incluyendo nuevos jugadores y respawns; partes tardías se vuelven a incorporar. Algunas prendas PBR/SurfaceAppearance no responden del mismo modo a Reflectance.
- **Control FOV seguro:** solo un arrastre iniciado en la perilla cambia el campo de visión. Tocar el riel o atravesar la perilla desde otro gesto no modifica valores. El zoom cinematográfico aplica el mismo patrón.
- **Tamaño de pantalla:** joystick circular y panel CINE se adaptan a las dimensiones disponibles. Los controles rápidos antiguos no regresan.
- **Migración segura:** los perfiles RC2 se importan y convierten al ajuste único de RC3; RC3 guarda en Arion_profiles_v9_rc3.json y no sobrescribe el archivo anterior.

## Movimiento y efectos

- En LOCK elige un jugador. En DRON puedes seguirlo, tocar un vehículo o seleccionar una pieza. Configura radio, altura, anticipación, respuesta, plano, órbita, tercios y obstáculos. El director recorre cuatro planos en orden normal o inverso. Permite fijar el plano actual.
- En DRON añade dos o más puntos, ajusta duración, curva y bucle antes de reproducir. Se puede reemplazar el último punto. Una entrada manual de movimiento o giro interrumpe la automatización incluso en pausa.
- CINE incorpora gran angular, dolly zoom sobre Lock, respiración y FOV dinámico. La perspectiva amplia aproxima el ojo de pez. SHADING incluye foco automático o manual, reflejos y Ultra Vision con contornos ocluidos. El Shading general conserva los colores y materiales. Algunas superficies PBR apenas responden a Reflectance.
- La calidad adaptativa reduce el trabajo de sombreado y los contornos según los tiempos de fotograma. El panel indica FPS, p95, p99 y calidad Q0–Q2. No cambia la resolución ni genera fotogramas.

[Informe de verificación](QA_v9.txt) · [Cambios](CHANGELOG_v9.txt)

## RC4

Se eliminó completamente la opción de viñeta, sus controles y su motor visual. Se mantienen Shading general, profundidad de campo, Ultra Vision y demás funciones. Los perfiles RC3 se importan sin sus antiguas propiedades de viñeta.

## Entorno de pruebas RC5

Ejecuta `bash tests/v9/run_rc5.sh` con Python 3 y Lua 5.4, o consulta [tests/v9/README.md](tests/v9/README.md) para usar Docker. Esta batería simula las APIs de Roblox: no sustituye la comprobación visual real en Android.
