# Cruce de Sombras — RPG 3D en Godot 4.5 (Android Móvil y Tablet)

Vertical Slice de un RPG de fantasía medieval realista/oscura desarrollado en **Godot 4.5** con renderer **Vulkan Mobile (`mobile`)**, pipeline **PBR completo**, compresión **ETC2/ASTC**, iluminación **IBL (HDRI 2K)**, **ACES Filmic** y terreno con **height-based blending** sin tiling evidente.

## Estado actual: Hito 1 completado
- **Terreno esculpido (`160 × 160 m`)** dividido en **16 chunks espaciales (`40 × 40 m`)** con colisión por chunk y consulta exacta de altura/normal/superficie.
- **Shader PBR móvil (`terrain_splat_pbr.gdshader`)** en solo **5 samplers GPU** (`Texture2DArray` de 5 capas: Pradera, Hojarasca/Bosque, Camino Tierra/Grava, Calzada Empedrada y Roca Triplanar en taludes):
  - **Height-based blending** real usando mapas de desplazamiento empaquetados en `ARMH.a`.
  - Perturbación orgánica de bordes del splatmap (cero cortes rectos).
  - Variación macro de baja frecuencia (albedo + roughness) y muestreo estocástico con `textureGrad` para eliminar repetición.
  - Escala física real (`1 unidad = 1 metro`).
- **Iluminación y atmósfera:** HDRI 2K CC0 (`qwantani_dusk_1_puresky_2k.hdr`), Tone Mapping **ACES Filmic**, niebla exponencial sincronizada con el horizonte y sol direccional con **CSM 4 cascadas**.
- **Inspección táctil Android / Tablet:** 1 dedo orbita, 2 dedos zoom/paneo, botones de vistas rápidas (*Cruce*, *Aldea*, *Bosque*, *Detalle Suelo*, *Aérea*), selector de perfil gráfico (*Rendimiento / Equilibrado / Alto*) y telemetría en vivo (FPS, Draw Calls, Tris, VRAM y superficie).

## Probar en Android (móvil o tablet)
Cada push a `main` compila automáticamente el **APK nativo ARM64 (`arm64-v8a`)** mediante GitHub Actions:
1. Abre la pestaña **Actions** en GitHub → selecciona la última ejecución de **Build Android APK (Godot 4.5.2)**.
2. Descarga el artefacto **`cruce-de-sombras-android-apk`**, descomprime el `.zip` e instala `cruce-de-sombras.apk` en tu móvil o tablet Android.

## Próximos hitos
- **Hito 2:** Set Dressing en 3 escalas (casas medievales, bosque, rocas/vallas/farolas e instancing GPU de hierba y arbustos).
- **Hito 3:** Protagonista modular ensamblado desde `Armaduras-glb`, locomoción táctil (joystick virtual) y cámara en 3ª persona (`SpringArm3D`).
- **Hito 4:** NPC aldeano modular (`Armaduras-glb`) con diálogo en el cruce.
- **Hito 5:** Enemigo modular (`Armaduras-glb`) con IA por estados y combate básico (ataque, bloqueo, esquiva táctil).
- **Hito 6:** HUD RPG completo, audio y pulido final de rendimiento móvil.
