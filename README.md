# Cruce de Sombras — RPG 3D en Godot 4.5 (Android Móvil y Tablet)

**Capítulo I · «El Juramento de Piedralta» (`v1.1.0-cap1-piedralta`)** — RPG de fantasía medieval realista/oscura desarrollado en **Godot 4.5** con renderer **Vulkan Mobile (`mobile`)**, pipeline **PBR completo**, compresión VRAM **ETC2/ASTC**, iluminación **IBL (HDRI 2K)**, **ACES Filmic**, sombras en cascada (**CSM**) y terreno con **height-based blending** sin tiling evidente.

## Novedades del Capítulo I (v1.1)
- **Personajes y animaciones reales (`rpg-cruce-de-caminos`):**
  - **Kaelen** (`kaelen.glb`, 13 clips reales: `Idle`, `Walk`, `run`, `jump`, `golpe1`, `golpe2`, `dodge`, `Hit`, `victory`, `Death`, `h1`, `h2`, `h3`) gestionado por [`HeroAnimator`](src/player/hero_animator.gd) con preservación de fase entre caminar/correr, *coyote time* y pasos sincronizados con la animación.
  - **Armadura de Centinela** (`centinela.glb`) como recompensa de capítulo (`PV 145/145`, daño `×1.35`).
  - **Torin, Herrero de Piedralta** (`torin.glb`, clips nativos `idle`, `talk`, `arms_crossed`, `thumbs_up`, `repair`) y **Sira, Vigía del Cruce** (`sira.glb`, gestos cúbicos generados por [`NpcGestures`](src/entities/npc/npc_gestures.gd)).
- **Historia propia en 4 pasos (`QuestManager`):**
  1. Habla con **Torin** junto a la fuente de **Piedralta**.
  2. Examina la **Estela de los Veladores** para despertar el arte **Tajo de Ceniza** (`h1`, onda dorada [`SlashWave`](src/combat/slash_wave.gd)).
  3. Derrota a **Fenrok, Lobo del Averno** (`enemigos-demonios`) en el *Bosque Sombrío*.
  4. Regresa con **Torin** para recibir la **Armadura de Centinela**.
- **HUD v1.1:** panel de misión en vivo, botones táctiles ergonómicos en arco (**Atacar**, **Saltar**, **Tajo**, **Esquiva**, **Correr**, **Hablar/Examinar**), barras numéricas `PV`/`RES` y de jefe, selector de calidad y **Audio: ON/OFF**.

## Base técnica (Vertical Slice v1.0)
- **Terreno y PBR:** heightmap esculpido `160 × 160 m` (16 chunks con colisión trimesh), shader `terrain_splat_pbr.gdshader` de 5 capas en `Texture2DArray`, *height-based blending*, UV estocástico y macro-variación.
- **Escena en 3 escalas:** casas horneadas de `pueblo-casas.js` con PBR 1K de Poly Haven, bosque `@dgreenheck/ez-tree`, flora `WeedsJS`, faroles CC0 `street_lamp_01.glb` y CSM de 2 cascadas.
- **Enemigo (`enemigos-demonios`):** **Fenrok, Lobo del Averno** (`demonio_lobo_LOD1.glb`, 7 animaciones, base `animaJS` MIT) con IA por estados, `HealthComponent`, `Hurtbox3D` y `Hitbox3D`.
- **Audio y optimización Android:** 17 WAV sintetizados propios (~496 KB), persistencia en `user://settings.cfg` y compresión VRAM **ETC2/ASTC + S3TC/BPTC** en todas las texturas 3D (incluidas las 46 de los nuevos personajes).

## Controles
- **Android (móvil/tablet):** joystick izquierdo, arrastrar en la mitad derecha para orbitar cámara, pellizco para zoom, y botones **Atacar**, **Saltar**, **Tajo** (*Tajo de Ceniza*), **Esquiva**, **Correr** y **Hablar / Examinar** (contextual).
- **Escritorio:** `WASD` mover, `Shift` correr, `Clic izq` / `F` / `J` atacar, `Clic der` / `R` Tajo de Ceniza, `Espacio` saltar, `C` esquivar, `E` hablar/examinar/avanzar diálogo, `Arrastrar der/central` orbitar cámara, `Rueda` zoom, `F3` telemetría.

## Probar en Android (móvil o tablet)
Cada push a `main` compila automáticamente el **APK nativo ARM64 (`arm64-v8a`)** mediante GitHub Actions:
1. Abre la pestaña **Actions** en GitHub → selecciona la última ejecución de **Build Android APK (Godot 4.5.2)**.
2. Descarga el artefacto **`cruce-de-sombras-android-apk`**, descomprime el `.zip` e instala `cruce-de-sombras.apk` en tu móvil o tablet Android.
