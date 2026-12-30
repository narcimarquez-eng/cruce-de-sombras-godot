# Cruce de Sombras — RPG 3D en Godot 4.5 (Android Móvil y Tablet)

Vertical Slice de un RPG de fantasía medieval realista/oscura desarrollado en **Godot 4.5** con renderer **Vulkan Mobile (`mobile`)**, pipeline **PBR completo**, compresión **ETC2/ASTC**, iluminación **IBL (HDRI 2K)**, **ACES Filmic** y terreno con **height-based blending** sin tiling evidente.

## Estado actual: Hito 4 completado (NPC Aldeano modular + Interacción + Diálogo)
- **NPC Aldeano «Bram, Guarda de Umbría» (`villager_npc.tscn` / `villager_npc.gd`):** ensamblado 100% de forma modular con **`ArmadurasCharacter`** desde **`narcimarquez-eng/Armaduras-glb`** (*Túnica y Esclavina del Eclipse*, *Faja*, *Mangas*, *Falda*, *Botas*, *Báculo del Recluta*, piel `piel_mayor.webp` y cabello canoso), postura de reposo y gestos al conversar.
- **Interacción por proximidad y diálogo ramificado (`dialogue_data.gd` / `dialogue_box.tscn`):** detección mediante `Area3D`, placa flotante contextual, giro suave hacia el jugador, botón táctil dorado **Hablar** (o `[E]`), bloqueo de movimiento durante la conversación y elecciones táctiles / por teclado (`1`/`2`/`3`/`Esc`).
- **Base Hitos 1–3:** protagonista modular *León Rugiente* (`Armaduras-glb`), cámara `SpringArm3D`, controles táctiles Android, terreno esculpido `160 × 160 m` con *height-based blending*, casas `pueblo-casas.js` con PBR Poly Haven, árboles `EZ-Tree`, flora `WeedsJS`, faroles CC0 `street_lamp_01.glb` y CSM de 2 cascadas.

## Probar en Android (móvil o tablet)
Cada push a `main` compila automáticamente el **APK nativo ARM64 (`arm64-v8a`)** mediante GitHub Actions:
1. Abre la pestaña **Actions** en GitHub → selecciona la última ejecución de **Build Android APK (Godot 4.5.2)**.
2. Descarga el artefacto **`cruce-de-sombras-android-apk`**, descomprime el `.zip` e instala `cruce-de-sombras.apk` en tu móvil o tablet Android.

## Próximos hitos
- **Hito 5:** Enemigo modular (`Armaduras-glb`) con IA por estados y combate básico (ataque, bloqueo, esquiva con i-frames).
- **Hito 6:** HUD RPG completo (vida, resistencia, vida enemigo), audio, optimización de peso del APK y pulido final de rendimiento móvil.
