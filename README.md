# Cruce de Sombras — RPG 3D en Godot 4.5 (Android Móvil y Tablet)

Vertical Slice **v1.0** de un RPG de fantasía medieval realista/oscura desarrollado en **Godot 4.5** con renderer **Vulkan Mobile (`mobile`)**, pipeline **PBR completo**, compresión VRAM **ETC2/ASTC**, iluminación **IBL (HDRI 2K)**, **ACES Filmic**, sombras en cascada (**CSM**) y terreno con **height-based blending** sin tiling evidente.

## Vertical Slice v1.0 completado (Hitos 1–6)
- **Hito 1 — Terreno y PBR:** heightmap esculpido `160 × 160 m` (16 chunks con colisión trimesh), shader `terrain_splat_pbr.gdshader` de 5 capas en `Texture2DArray` (`aerial_grass_rock`, `forest_leaves_02`, `dry_ground_01 + camino_grava`, `mossy_cobblestone + camino_adoquin`, `rock_face`), *height-based blending*, UV estocástico y macro-variación.
- **Hito 2 — Escena en 3 escalas:** casas medievales horneadas desde `pueblo-casas.js` con materiales PBR 1K de Poly Haven, muro de sillería triplanar, bosque real `@dgreenheck/ez-tree` (`roble`, `pino`, `arce`), pradera/helechos `WeedsJS`, faroles CC0 `street_lamp_01.glb` y CSM de 2 cascadas.
- **Hito 3 — Protagonista modular (`Armaduras-glb`):** ensamblador [`ArmadurasCharacter`](src/entities/common/armaduras_character.gd) con conjunto *León Rugiente*, cabeza MakeHuman optimizada y pelo `corto.glb`; cámara RPG `SpringArm3D` y controles táctiles Android.
- **Hito 4 — NPC y diálogo ramificado:** **Bram, Guarda de Umbría** (`Armaduras-glb`, conjunto *Eclipse* + *Báculo del Recluta*), detección por proximidad `Area3D`, giro suave, botón táctil **Hablar** / `[E]` y diálogo con elecciones.
- **Hito 5 — Enemigo y combate (`enemigos-demonios`):** **Fenrok, Lobo del Averno** (`demonio_lobo_LOD1.glb`, 7 animaciones integradas, base `animaJS` MIT) con IA por estados (*Patrulla*, *Persecución*, *Telegrafía*, *Ataque*, *Recuperación*, *Aturdimiento*, *Retorno*, *Muerte/Respawn*), `HealthComponent`, `Hurtbox3D`, `Hitbox3D`, combo de 2 tajos, bloqueo con escudo y esquiva con *i-frames*.
- **Hito 6 — Audio, optimización Android y pulido v1.0:**
  - `AudioManager` con ambiente de viento/bosque en bucle y 16 efectos WAV sintetizados propios (~496 KB: 5 pisadas por superficie, espada, escudo, esquiva, lobo y UI).
  - Adelgazamiento APK/VRAM: eliminados los 83 *morph targets* de `cabeza.glb` (`1,84 MB → 255 KB`), borrado `muro_patio.glb` huérfano y activada compresión VRAM **ETC2/ASTC + S3TC/BPTC** en 144 texturas 3D.
  - Persistencia en `user://settings.cfg` (calidad gráfica y silencio de audio), distancia de sombras escalada por perfil (`36 m / 52 m / 60 m`), botón **Audio: ON/OFF** y barras numéricas `PV`/`RES` y de **Fenrok**.

## Controles
- **Android (móvil/tablet):** joystick izquierdo, arrastrar en la mitad derecha para orbitar cámara, pellizco para zoom, y botones **Atacar**, **Escudo** (*mantener*), **Esquiva**, **Correr** y **Hablar** (contextual cerca de Bram).
- **Escritorio:** `WASD` mover, `Shift` correr, `Clic izq` / `F` / `J` atacar, `Clic der` (mantener) / `Q` escudo, `Espacio` esquivar, `E` hablar/avanzar diálogo, `Arrastrar der/central` orbitar cámara, `Rueda` zoom, `F3` alternar telemetría.

## Probar en Android (móvil o tablet)
Cada push a `main` compila automáticamente el **APK nativo ARM64 (`arm64-v8a`)** mediante GitHub Actions:
1. Abre la pestaña **Actions** en GitHub → selecciona la última ejecución de **Build Android APK (Godot 4.5.2)**.
2. Descarga el artefacto **`cruce-de-sombras-android-apk`**, descomprime el `.zip` e instala `cruce-de-sombras.apk` en tu móvil o tablet Android.
