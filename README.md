# 🎨 TussyPlop

**AI Color Palette Generator** — On-device semantic color matching powered by EmbeddingGemma-300M.

Describe a mood, scene, or feeling in natural language. TussyPlop converts it into embeddings and finds the most semantically similar colors from a curated library of ~150 colors.

> ✅ **MVP Funcional** — Windows x64 + Android builds OK

---

## Origin

TussyPlop is a local, offline implementation of the concept behind **[Google's mood-palette](https://huggingface.co/spaces/google/mood-palette)** (HuggingFace Space).

The original runs in the cloud via a hosted model. TussyPlop takes that same idea and brings it fully on-device — no API calls, no internet required at runtime, no data leaving the device. Same concept, different philosophy.

---

## Stack

| Layer | Tech |
|-------|------|
| Framework | Flutter 3.9+ (Dart) |
| AI Model | [EmbeddingGemma-300M](https://huggingface.co/onnx-community/embeddinggemma-300m-ONNX) (ONNX) |
| Plugin | `flutter_embedder` v0.1.7 (Rust FFI via `flutter_rust_bridge`) |
| Runtime | ONNX Runtime v1.23.0 (`ort` crate `load-dynamic`) |
| Storage | `shared_preferences` |
| Platforms | Windows x64, Android (min SDK 24) |

---

## How It Works

```
User Input → EmbeddingGemma → Query Embedding
                                    ↓
Color Library → Pre-computed Embeddings → Cosine Similarity → Top K Colors
```

1. **Startup**: Downloads model from HuggingFace (~300MB), pre-computes embeddings for all ~150 colors in batches of 10
2. **Query**: User text → embedding → cosine similarity search against color library
3. **Result**: Top K matching colors with scores, HEX / RGB / HSL values

---

## Project Structure

```
lib/
├── main.dart                   # Entry point, platform-specific native init
├── app.dart                    # MaterialApp, dark theme, Material 3
├── models/
│   └── color_entry.dart        # ColorEntry model with embedding field
├── screens/
│   └── home_screen.dart        # Editor tab + Saved palettes tab
├── services/
│   ├── embedding_service.dart  # GemmaEmbedder + cosine similarity search
│   └── palette_storage.dart    # SharedPreferences JSON persistence
└── widgets/
    ├── color_swatch_card.dart  # Individual color card (HEX / RGB / HSL)
    └── palette_strip.dart      # Horizontal palette preview strip

assets/
└── color_library.json          # ~150 curated colors with semantic descriptions

scripts/
└── post_build_windows.ps1      # Copies onnxruntime.dll to build output
```

---

## Setup

```bash
flutter pub get
```

### Windows

```bash
flutter build windows
.\scripts\post_build_windows.ps1
```

> ⚠️ **`onnxruntime.dll` v1.23.0 must be placed alongside the `.exe` after every build.**  
> The Release directory is wiped on each `flutter build windows`. Always run the post-build script.

#### Plugin CMake typo (flutter_embedder v0.1.7)

The plugin has a typo in `.plugin_symlinks/flutter_embedder/windows/CMakeLists.txt` that prevents the DLL from bundling:

```diff
- set(flutter_embedding_bundled_libraries ...)
+ set(flutter_embedder_bundled_libraries ...)
```

> ⚠️ This fix is overwritten by `flutter clean` — reapply manually after each clean.

### Android

```bash
flutter build apk
```

ONNX Runtime is bundled automatically via Maven AAR. No post-build steps needed.

---

## Critical Version Note

`ort-sys 2.0.0-rc.11` requires `ORT_API_VERSION = 23` → **ONNX Runtime v1.23.0 exactly**.  
v1.20.x and below crash with:
```
OrtGetApiBase: GetProcAddress error 127
```

---

## Known Issues

| ID | Issue | Severity |
|----|-------|----------|
| BUG-01 | CMake typo in `flutter_embedder` v0.1.7 — resets on `flutter clean` | Medium |
| BUG-02 | `onnxruntime.dll` not auto-bundled on Windows — manual post-build required | Medium |
| BUG-03 | `resolve_symlinks.ps1` non-fatal AppData path error during cargokit build | Low |

---

## Roadmap

- [ ] Automate `onnxruntime.dll` post-build via CMakeLists.txt
- [ ] Cache pre-computed color embeddings for fast startup
- [ ] Test APK on physical Android device
- [ ] Export palette as PNG image
- [ ] Share palette via share intent
- [ ] Expand color library to 300+ colors

---

## Inspiration & References

- [color-thief](https://github.com/lokesh/color-thief)
- [go-colorful](https://github.com/lucasb-eyer/go-colorful)
- [kolorwheel.js](https://github.com/ern0/kolorwheel.js)
- [mood-palette by Google (HuggingFace)](https://huggingface.co/spaces/google/mood-palette) — **direct inspiration for this project**
- [embeddinggemma-300m-ONNX](https://huggingface.co/onnx-community/embeddinggemma-300m-ONNX)
- [flutter_embedder (pub.dev)](https://pub.dev/packages/flutter_embedder)
- [color_palette_plus](https://github.com/ishangavidusha/color_palette_plus)

---

*TussyPlop — Personal tool. Built with Flutter + Rust + on-device AI.*
