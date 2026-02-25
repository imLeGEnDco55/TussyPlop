# CONTEXT.md — TussyPlop

> Source of truth. Updated: 2026-02-24

## Status: ✅ MVP Funcional (Windows + Android builds OK)

## What Is This

AI Color Palette Generator que usa EmbeddingGemma-300M on-device para generar paletas de color semánticas desde texto natural.

## Stack

- **Flutter 3.9+** (Dart)
- **flutter_embedder v0.1.7** — Plugin Rust FFI para ONNX inference
- **ort 2.0.0-rc.11** — Rust crate para ONNX Runtime (load-dynamic)
- **ONNX Runtime v1.23.0** — Runtime obligatorio (API version 23)
- **EmbeddingGemma-300M** — Modelo de embeddings descargado de HuggingFace

## Architecture

```
main.dart → initFlutterEmbedder(path) → RustLib.init() + initOrt()
                                              ↓
HomeScreen → EmbeddingService.initialize() → ModelManager → HuggingFace download
                                              ↓
           → EmbeddingService.findPalette() → GemmaEmbedder.embed() → cosine similarity
```

## Decisiones Técnicas

1. **On-device inference** — No API calls, modelo local ONNX
2. **load-dynamic** — ort crate carga onnxruntime.dll en runtime, no linkeo estático
3. **try-catch en main** — App siempre llega a runApp() aunque falle el native init
4. **Path absoluto Windows** — Platform.resolvedExecutable para resolver DLL path

## Bugs Conocidos

1. **CMake typo en plugin** — `flutter_embedding` → `flutter_embedder` en CMakeLists.txt (se resetea con flutter clean)
2. **onnxruntime.dll no bundled** — Hay que copiar manualmente post-build en Windows
3. **resolve_symlinks.ps1** — Error no-fatal de AppData path durante build (cargokit)

## Next Steps

- [ ] Automatizar post-build en CMakeLists.txt del proyecto
- [ ] Probar APK en dispositivo Android
- [ ] Exportar paleta como imagen PNG
- [ ] Compartir paleta (share intent)
- [ ] Mejorar color library con más colores descriptivos
- [ ] Cache de embeddings pre-computados para startup rápido
