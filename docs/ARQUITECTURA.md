# Arquitectura Técnica — Cruce de Sombras (Godot 4.5 · Android Mobile)

## 1. Principios de Ingeniería y Arte Técnico
- **Motor y Renderer:** Godot 4.5 (`Mobile` / Vulkan Mobile) optimizado para teléfonos y tablets Android (`arm64-v8a`), totalmente compatible con pruebas en escritorio.
- **Escala física real:** `1 unidad Godot = 1 metro`. Todas las repeticiones UV del terreno y arquitectura se expresan en metros físicos reales.
- **Pipeline PBR completo:**
  - `Albedo` en espacio **sRGB** (`source_color`).
  - `Normal Map` en espacio tangente **OpenGL (`+Y`)** (convención nativa de Godot 4, verificada contra `nor_gl` de Poly Haven).
  - `ARM + Height` empaquetado en espacio **lineal** (`R = AO`, `G = Roughness`, `B = Metallic`, `A = Height/Displacement`).
  - Compresión VRAM **ETC2 / ASTC** en Android (y **BPTC/S3TC** en escritorio) con mipmaps completos y filtrado anisotrópico `x4` (escalable a `x8` en preset Alto).

## 2. Terreno PBR (`160 × 160 m`, 16 chunks espaciales)
- **Malla:** 16 chunks independientes (`4 × 4` de `40 × 40 m`, paso de `1.0 m`) generados desde `assets/textures/masks/terrain_heightmap.png` (16 bits) para frustum culling agresivo en móvil y colisión exacta (`ConcavePolygonShape3D` por chunk).
- **Empaquetado móvil (`Texture2DArray`):** las 5 capas PBR (Pradera, Bosque/Hojarasca, Camino Tierra/Grava, Calzada Empedrada y Roca de Talud) se consolidan en **3 `sampler2DArray`** (`albedo`, `normal`, `armh`) + 2 máscaras (`splatmap`, `macro_noise`) = **5 samplers totales**, respetando el presupuesto de GPU móvil.
- **Anti-Tiling y Blending orgánico:**
  - Perturbación de bordes del splatmap con ruido multi-octava.
  - **Height-based blending** real usando el canal `A` (Displacement) de `armh_array`.
  - Proyección **triplanar world-space** automática de roca (`rock_face`) en pendientes pronunciadas.
  - Variación de macro-escala de albedo/roughness + muestreo estocástico opcional en capas extensas (pradera/bosque) para eliminar patrones repetitivos.

## 3. Personajes modulares (`Armaduras-glb`)
A partir del Hito 3, protagonista, NPC aldeano y enemigo se ensamblarán dinámicamente mediante el ensamblador modular de `Armaduras-glb` (cuerpo base, cabezas, peinados y piezas de armadura por ranura) en lugar de modelos estáticos cerrados.

## 4. Capas de Colisión 3D
1. `Terrain` · 2. `StaticWorld` · 3. `Player` · 4. `NPC` · 5. `Enemy` · 6. `Hitbox` · 7. `Hurtbox` · 8. `Interactable`.
