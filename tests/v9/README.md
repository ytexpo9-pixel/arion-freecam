# Arion Cam — Entorno reproducible de pruebas RC5

El entorno **ejecuta el script real** `Arion_Freecam.lua` con simuladores de APIs Roblox en Lua 5.4. **No es Roblox Studio ni un motor de renderizado**: las pruebas de interfaz táctil utilizan eventos simulados y las de Shading comprueban propiedades, no la imagen final.

## Arranque rápido

Desde la raíz del repositorio:

```bash
python3 src/v9/build.py --check
bash tests/v9/run_rc5.sh
```

Requisitos: Python 3.9+ y `lua5.4`, `lua` o `texlua`. Alternativamente, con Docker:

```bash
docker build -f tests/v9/Dockerfile -t arion-qa .
docker run --rm arion-qa
```

El runner para al primer error y devuelve un código de salida distinto de cero.

## Qué cubre

| Batería | Objetivo |
| --- | --- |
| `mock.lua` | Ciclo de vida, historial, UI, perfiles, streaming, cierre y efectos. Adaptada a RC5; conserva pruebas de comportamiento antiguo aplicables. |
| `gmock.lua` | Reflejos y su restauración, DOF, contornos, calidad adaptativa y eliminación de viñeta. |
| `lmock.lua` | Reapariciones, pérdida de cámara, prioridad de render y liberación sin fugas. |
| `test_motion.lua` | Director y movimiento a 15, 30, 60 y 120 FPS simulados. |
| `rc5_regression.lua` | Menús de diferentes tamaños, avatares remotos y respawns, accesorios tardíos, bloqueo de FOV por dedo, reflectancia de bloques y rescaneo tras cambiar intensidad. |

## Límites

- Los mocks **no reproducen** iluminación real, materiales PBR, colisiones, networking, latencia ni la gestión completa de UI de Roblox.
- La simulación de `AbsolutePosition/AbsoluteSize` no sustituye la inspección visual en Android.
- `lua5.4` y `texlua` no son compiladores oficiales de Luau; un resultado verde aquí **no certifica** compatibilidad completa con el ejecutor móvil.
- La batería RC5 prueba eventos y propiedades observables, sin hacer afirmaciones sobre FPS reales ni acabado aceitoso.

## Comprobaciones manuales pendientes

1. En Roblox Studio, probar dispositivo emulado 320×240, 360×800, 800×360 y pantalla de teléfono real, verificando área segura, footer y joystick.
2. Validar un gesto iniciado fuera del knob FOV, un dedo sobre el knob sin movimiento y dos dedos simultáneos; confirmar Undo.
3. Probar avatares R6 y R15, varias personas, accesorios y ropa por capas, con Shading a 10 % y 100 %.
4. Medir FPS y memoria en Android/Delta y PC; registrar cualquier conflicto de cámara del juego.
5. Confirmar que desactivar el Shading recupera las propiedades originales y no cambia las propiedades físicas.
