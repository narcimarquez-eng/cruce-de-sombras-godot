# Cruce de Sombras — RPG 3D en Godot 4.5 (Android Móvil y Tablet)

Vertical Slice de un RPG de fantasía medieval realista/oscura desarrollado en **Godot 4.5** con renderer **Vulkan Mobile (`mobile`)**, pipeline **PBR completo**, compresión **ETC2/ASTC**, iluminación **IBL (HDRI 2K)**, **ACES Filmic** y terreno con **height-based blending** sin tiling evidente.

## Estado actual: Hito 2 completado (Set Dressing en 3 escalas)
- **Escala Macro (`macro_village.gd`):**
  - Aldea medieval en la plazoleta oeste: 3 casas (`casa_entramado.glb`, `casa_dos_plantas.glb`, `casa_rustica.glb`), fuente (`fuente.glb`) y muro de acceso (`muro_patio.glb`), ancladas por las 4 esquinas al relieve para evitar flotación y con colisiones `StaticWorld`.
  - Bosque Sombrío y cinturón perimetral: **32 robles medievales PBR** instanciados en GPU (`TreeArchetypeBuilder`, tronco + copa con normales volumétricas = **2 draw calls**), **28 pinos** instanciados (`pino.glb`) y tronco caído narrativo (`tronco.glb`).
- **Escala Meso (`meso_props.gd`):**
  - Poste indicador del cruce (`crossroads_signpost.gd`) con tablones «Aldea de Umbría» / «Bosque Sombrío» y farol colgante CC0 (`wooden_lantern_01.glb`).
  - **5 faroles diegéticos** (`lantern_light.tscn`) con llama emisiva cálida, parpadeo sutil y `OmniLight3D` con `distance_fade` sin sombras (presupuesto móvil).
  - Vallas (`valla.glb`), 16 rocas musgosas ancladas (`boulder_01.glb`, `rock_moss_set_01.glb`), barriles, cajas, banco, leñera y tocones.
- **Escala Micro (`micro_scatter.gd`, GPU Instancing — 3 draw calls totales):**
  - **Hierba 3D curva opaca** (hasta 3 200 matas, cero *alpha-overdraw* móvil) con shader de viento y translucidez (`foliage_wind.gdshader`).
  - **Arbustos recortados** (`bush_s01.png`, hasta 260) en bordes del bosque y transiciones.
  - **Guijarros PBR** (hasta 550) en los hombros de caminos y taludes.
  - Densidad dinámica según el perfil gráfico (*Rendimiento 45% / Equilibrado 75% / Alto 100%*).
- **Base del Hito 1:** Terreno esculpido `160 × 160 m` (16 chunks), shader PBR de 5 samplers con `Texture2DArray`, *height-based blending*, HDRI 2K CC0, ACES Filmic y CSM 4 cascadas.

## Probar en Android (móvil o tablet)
Cada push a `main` compila automáticamente el **APK nativo ARM64 (`arm64-v8a`)** mediante GitHub Actions:
1. Abre la pestaña **Actions** en GitHub → selecciona la última ejecución de **Build Android APK (Godot 4.5.2)**.
2. Descarga el artefacto **`cruce-de-sombras-android-apk`**, descomprime el `.zip` e instala `cruce-de-sombras.apk` en tu móvil o tablet Android.

## Próximos hitos
- **Hito 3:** Protagonista modular ensamblado desde `Armaduras-glb`, locomoción táctil (joystick virtual) y cámara en 3ª persona (`SpringArm3D`).
- **Hito 4:** NPC aldeano modular (`Armaduras-glb`) con diálogo en el cruce.
- **Hito 5:** Enemigo modular (`Armaduras-glb`) con IA por estados y combate básico (ataque, bloqueo, esquiva táctil).
- **Hito 6:** HUD RPG completo, audio y pulido final de rendimiento móvil.
