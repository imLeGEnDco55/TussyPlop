# AGENTS.md — TussyPlop

> Guía para agentes de IA (Codex, Claude, Copilot, etc.) que trabajen en este repositorio.

---

## What Is This

**TussyPlop** es una implementación local y offline del concepto detrás de **[Google's mood-palette](https://huggingface.co/spaces/google/mood-palette)** (HuggingFace Space).

El original corre en la nube con un modelo hosteado. TussyPlop toma exactamente esa misma idea y la lleva completamente on-device: sin llamadas a API, sin internet en runtime, sin datos saliendo del dispositivo.

Usa EmbeddingGemma-300M corriendo localmente vía ONNX Runtime. No hay backend. No hay API keys. Todo es local.

---

## Architecture At a Glance

```
main.dart → initFlutterEmbedder(path)
                  ↓
            RustLib.init() + initOrt()
                  ↓
         EmbeddingService.initialize()
                  ↓
         ModelManager → HuggingFace download (~300MB, cached)
                  ↓
         GemmaEmbedder.embed(color_library) → pre-computed embeddings
                  ↓
         EmbeddingService.findPalette(userText)
                  ↓
         cosine_similarity → Top K ScoredColor
```

---

## Key Files

| File | Role |
|------|------|
| `lib/services/embedding_service.dart` | Core AI logic — embedding + cosine search |
| `lib/services/palette_storage.dart` | Persistence via SharedPreferences |
| `lib/screens/home_screen.dart` | Main UI — all state management lives here |
| `lib/models/color_entry.dart` | Data model: name, hex, rgb, hsl, embedding |
| `assets/color_library.json` | ~150 curated colors with semantic descriptions |
| `scripts/post_build_windows.ps1` | Post-build script — copies onnxruntime.dll |

---

## Rules for Agents

### ✅ DO

- **Preserve the try-catch in `main()`** — `runApp()` must always be reached even if native init fails
- **Keep batch size ≤ 10** in `_precomputeColorEmbeddings()` — larger batches cause OOM on Android
- **Use `Platform.resolvedExecutable`** for resolving DLL paths on Windows — relative paths don't work with `load-dynamic`
- **Report progress** via the `onProgress` callback in `EmbeddingService.initialize()` — the loading screen depends on it
- **Keep color descriptions semantic and rich** in `color_library.json` — they directly affect match quality
- **Maintain dark theme consistency** — surface `#1A1A1A`, primary `#6EE7B7`, accent `#3A86FF`

### ❌ DO NOT

- **Do not switch to static linking** for ONNX Runtime on Windows — `load-dynamic` is intentional
- **Do not remove the `resume: true`** flag in `fromHuggingFace()` — the model is ~300MB and interrupted downloads must be resumable
- **Do not increase `maxConnections`** above 4 in `fromHuggingFace()` — HuggingFace rate-limits aggressively
- **Do not add API calls** — this is an on-device-only app by design
- **Do not use `flutter_embedding_bundled_libraries`** — it's a typo; the correct variable is `flutter_embedder_bundled_libraries`
- **Do not add web platform support** — ONNX Runtime + Rust FFI is incompatible with Flutter Web

---

## Active Bugs to Be Aware Of

### BUG-01 — CMake typo (flutter_embedder v0.1.7)
**File:** `.plugin_symlinks/flutter_embedder/windows/CMakeLists.txt`  
**Problem:** Variable name typo prevents DLL from bundling on Windows.  
**Fix:**
```diff
- set(flutter_embedding_bundled_libraries ...)
+ set(flutter_embedder_bundled_libraries ...)
```
**Note:** Resets on `flutter clean`. Do not automate a fix that calls `flutter clean`.

### BUG-02 — onnxruntime.dll not auto-bundled
**Problem:** Windows Release directory is wiped each build. DLL must be re-copied manually.  
**Planned fix:** Add `install()` command in `windows/CMakeLists.txt` to copy DLL automatically.

### BUG-03 — resolve_symlinks.ps1 non-fatal error
**Problem:** Cargokit logs an AppData path warning during build.  
**Status:** Non-fatal. Do not try to suppress by modifying cargokit internals.

---

## Adding Colors to the Library

Edit `assets/color_library.json`. Each entry must follow this schema:

```json
{
  "name": "Color Name",
  "hex": "#RRGGBB",
  "description": "semantic keywords, mood, associations, synonyms"
}
```

**Tips for good descriptions:**
- Include mood words: `warm`, `cold`, `energetic`, `calm`, `melancholic`
- Include scene/context: `beach`, `forest`, `urban`, `night sky`
- Include texture/material associations: `velvet`, `concrete`, `glass`, `wood`
- More synonyms = better semantic coverage = better match quality

---

## Platform-Specific Notes

### Windows
- ONNX Runtime loaded via `load-dynamic` — DLL must be in the same directory as the `.exe`
- Path resolution uses `Platform.resolvedExecutable` — do not change to relative paths
- Run `scripts/post_build_windows.ps1` after every `flutter build windows`

### Android
- ONNX Runtime bundled via Maven AAR (`com.microsoft.onnxruntime:onnxruntime-android:1.23.0`)
- `minSdk = 24` — do not lower this
- JVM heap set to `-Xmx8G` in `gradle.properties` — do not reduce

---

## Testing

Currently there is only a smoke test (`test/widget_test.dart`).  
When adding tests, prioritize:
1. `EmbeddingService.findPalette()` — verify cosine similarity returns sorted results
2. `PaletteStorage` — verify save/load JSON round-trip
3. Color library JSON schema validation

---

*Last updated: 2026-02-24 — Status: MVP ✅*
