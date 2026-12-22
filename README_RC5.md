# Arion Cam v9.0.4 RC5 — Calidad y entorno de pruebas

Basado en RC4, mantiene el control general de Shading y no restaura los acabados ni la viñeta eliminados.

### Cambios

- Menú adaptativo con UIScale, evitando la superposición entre el área de contenidos y los controles del pie en pantallas bajas.
- Desplazamiento/clamp respetando la escala efectiva de los paneles.
- Colas de Shading preservadas durante cambios de intensidad; una exploración consolidada detecta piezas que antes no necesitaban reflectancia adicional.
- Todos los avatares cargados, accesorios y respawns siguen bajo el mismo Shading local.
- Prueba de regresión para FOV exclusivo desde la perilla y por dedo de origen; se mantiene el comportamiento de Undo.
- Compatibilidad de perfiles con RC4 y guardado en archivo nuevo `Arion_profiles_v9_rc5.json`.
- Entorno ejecutable `tests/v9/run_rc5.sh`, `tests/v9/Dockerfile` y pruebas Lua.

Para ejecutar las pruebas: `bash tests/v9/run_rc5.sh`. Ver [tests/v9/README.md](tests/v9/README.md) para instrucciones, cobertura y límites.

**No se han ejecutado pruebas de renderizado ni controles en un dispositivo Android real.**
