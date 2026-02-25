# CONTEXT.md — TussyPlop

> Source of truth. Updated: 2026-02-25

## Status: ✅ MVP Funcional — TCG Card Hand UI

## What Is This

AI Color Palette Generator que usa EmbeddingGemma-300M on-device para generar paletas de color semánticas desde texto natural. Presenta los colores como una **mano de cartas TCG** en abanico.

## Stack

- **Flutter 3.9+** (Dart)
- **flutter_embedder v0.1.7** — Plugin Rust FFI para ONNX inference
- **ort 2.0.0-rc.11** — Rust crate para ONNX Runtime (load-dynamic)
- **ONNX Runtime v1.23.0** — Runtime obligatorio (API version 23)
- **EmbeddingGemma-300M** — Modelo de embeddings descargado de HuggingFace
- **shared_preferences** — Persistencia de formato de color (HEX/RGB/HSL)

## Architecture

```
main.dart → initFlutterEmbedder(path) → RustLib.init() + initOrt()
                                              ↓
HomeScreen → EmbeddingService.initialize() → ModelManager → HuggingFace download
                                              ↓
           → EmbeddingService.findPalette() → GemmaEmbedder.embed() → cosine similarity
                                              ↓
           → CardHand(colors, format) → TcgCard × N → fan layout con Transform + rotación
```

## UI Flow

1. **Input**: texto libre + suggestion chips → Generar
2. **Resultado**: mano de cartas TCG en abanico (3/5/8 cartas)
3. **Interacción**: tap → copia código | long-press → expande carta
4. **Settings**: toggle HEX/RGB/HSL en header (persistido)
5. **Guardadas**: tab con paletas salvadas

## Key Files

- `lib/widgets/tcg_card.dart` — Carta individual con gradiente, shine, glassmorphism
- `lib/widgets/card_hand.dart` — Layout en abanico con geometría de arco
- `lib/screens/home_screen.dart` — Pantalla principal con tabs editor/guardadas
- `lib/services/embedding_service.dart` — ONNX inference + similarity search
- `lib/models/color_entry.dart` — Modelo de color

## Decisiones Técnicas

1. **On-device inference** — No API calls, modelo local ONNX
2. **load-dynamic** — ort crate carga onnxruntime.dll en runtime
3. **TCG card hand** — Presentación única vs. las típicas apps de paletas
4. **Fan geometry** — Arco parabólico con spread dinámico según N cartas
5. **Tap-to-copy** — Copia el código en el formato seleccionado (HEX/RGB/HSL)

## Bugs Conocidos

1. **CMake typo en plugin** — `flutter_embedding` → `flutter_embedder` en CMakeLists.txt (se resetea con flutter clean)
2. **onnxruntime.dll no bundled** — Hay que copiar manualmente post-build en Windows
3. **resolve_symlinks.ps1** — Error no-fatal de AppData path durante build (cargokit)
4. **Matrix4 deprecation** — `translate`/`scale` deprecated (info-level, no bloquea build)

## Next Steps

- [ ] Automatizar post-build en CMakeLists.txt del proyecto
- [ ] Probar APK en dispositivo Android
- [ ] Exportar paleta como imagen PNG
- [ ] Compartir paleta (share intent)
- [ ] Animación de entrada para las cartas (stagger)
- [ ] Cache de embeddings pre-computados para startup rápido
