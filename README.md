# Cruce de Sombras — RPG 3D en Godot 4.5 (Android Móvil y Tablet)

Vertical Slice de un RPG de fantasía medieval realista/oscura desarrollado en **Godot 4.5** con renderer **Vulkan Mobile (`mobile`)**, pipeline **PBR completo**, compresión **ETC2/ASTC**, iluminación **IBL (HDRI 2K)**, **ACES Filmic** y terreno con **height-based blending** sin tiling evidente.

## Estado actual: Hito 5 completado (Enemigo Demonio `enemigos-demonios` + IA + Combate)
- **Enemigo «Fenrok, Lobo del Averno» (`demon_enemy.tscn` / `demon_enemy.gd`):** procedente de **`narcimarquez-eng/enemigos-demonios`** (`demonio_lobo_LOD1.glb`, 7 animaciones integradas, base `animaJS` MIT, optimizado a `2,36 MB` con pelaje `RGBA`). IA por estados (*Patrulla*, *Persecución*, *Telegrafía*, *Ataque*, *Recuperación*, *Aturdimiento*, *Retorno*, *Muerte/Respawn*) en el linde este del *Bosque Sombrío*.
- **Sistema modular de combate (`src/combat/`):** `HealthComponent`, `Hurtbox3D` y `Hitbox3D` con anti doble golpe, combo de espada de 2 golpes, bloqueo con escudo (reducción de daño al 30% y coste de resistencia), esquiva con *i-frames*, flash de daño y respawn del jugador.
- **HUD de combate Android (`slice_inspector_hud.tscn`):** barras de **Vida/Resistencia**, barra superior de **Fenrok**, avisos flotantes de impacto/bloqueo y controles táctiles **Atacar**, **Escudo** (*mantener*), **Esquiva**, **Correr** y **Hablar**.
- **Base Hitos 1–4:** protagonista *León Rugiente* y NPC *Bram* (`Armaduras-glb`), diálogo ramificado, terreno `160 × 160 m` con *height-based blending*, casas `pueblo-casas.js`, árboles `EZ-Tree`, flora `WeedsJS` y CSM de 2 cascadas.

## Probar en Android (móvil o tablet)
Cada push a `main` compila automáticamente el **APK nativo ARM64 (`arm64-v8a`)** mediante GitHub Actions:
1. Abre la pestaña **Actions** en GitHub → selecciona la última ejecución de **Build Android APK (Godot 4.5.2)**.
2. Descarga el artefacto **`cruce-de-sombras-android-apk`**, descomprime el `.zip` e instala `cruce-de-sombras.apk` en tu móvil o tablet Android.

## Próximos hitos
- **Hito 6:** Audio ambiental y de combate, optimización de peso del APK (exclusión de texturas duplicadas dentro de `.glb`), y pulido final de rendimiento móvil.
