# Cruce de Sombras — RPG 3D en Godot 4.5 (Android Móvil y Tablet)

Vertical Slice de un RPG de fantasía medieval realista/oscura desarrollado en **Godot 4.5** con renderer **Vulkan Mobile (`mobile`)**, pipeline **PBR completo**, compresión **ETC2/ASTC**, iluminación **IBL (HDRI 2K)**, **ACES Filmic** y terreno con **height-based blending** sin tiling evidente.

## Estado actual: Hito 2 (Revisión Visual) completado
- **Casas de «Generador de Pueblos» (`Mundos-3.0/js/pueblo-casas.js`):** 3 casas medievales horneadas (`casa_pueblo_a/b/c.glb`) y vestidas en Godot con **materiales PBR 1K reales de Poly Haven** (`plastered_wall`, `medieval_blocks_05`, `dark_wood`, `roof_slates_02`, `clay_roof_tiles_02`, `metal_plate` y cristales cálidos de hogar), ancladas por las 4 esquinas al terreno.
- **Árboles reales `@dgreenheck/ez-tree` (MIT, `Mundos-3.0/js/arboles-ez.js`):** 22 robles monumentales (`ez_oak_0/1.glb`), 24 pinos de acantilado (`ez_pine_0.glb`) y 8 arces rojos otoñales (`ez_maple_0.glb`) instanciados en GPU con corteza PBR 1K y hojas fotográficas reales RGBA sobre shader seguro para Vulkan Mobile (`diffuse_lambert_wrap`, cero manchas negras).
- **Hierba y flora botánica real `WeedsJS` (MIT, `vendor/weedsjs/geometry.js`):** matas densas de pradera (`meadow`), hierba alta (`hay`), helechos de bosque (`woodFern`) y flora silvestre (`yarrow`) instanciados en GPU con AO de raíz y viento orgánico (`weeds_wind.gdshader`).
- **Terreno PBR con mezcla orgánica real:** *height-based blending* nítido piedra a piedra (`height_blend_sharpness = 0.075`), doble octava de perturbación de bordes, armonización tonal oscura medieval y guijarros oscuros restringidos solo a arcenes de tierra/taludes.
- **Faroles CC0 reales (`street_lamp_01.glb`):** sustituye al farol anterior por el modelo real de Poly Haven con llama cálida calibrada y niebla oscura equilibrada (sin sobreexposición).

## Probar en Android (móvil o tablet)
Cada push a `main` compila automáticamente el **APK nativo ARM64 (`arm64-v8a`)** mediante GitHub Actions:
1. Abre la pestaña **Actions** en GitHub → selecciona la última ejecución de **Build Android APK (Godot 4.5.2)**.
2. Descarga el artefacto **`cruce-de-sombras-android-apk`**, descomprime el `.zip` e instala `cruce-de-sombras.apk` en tu móvil o tablet Android.

## Próximos hitos
- **Hito 3:** Protagonista modular ensamblado desde `Armaduras-glb`, locomoción táctil (joystick virtual) y cámara en 3ª persona (`SpringArm3D`).
- **Hito 4:** NPC aldeano modular (`Armaduras-glb`) con diálogo en el cruce.
- **Hito 5:** Enemigo modular (`Armaduras-glb`) con IA por estados y combate básico (ataque, bloqueo, esquiva táctil).
- **Hito 6:** HUD RPG completo, audio y pulido final de rendimiento móvil.
