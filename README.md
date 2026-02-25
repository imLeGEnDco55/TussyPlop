# 🎨 TussyPlop

**AI Color Palette Generator** — On-device semantic color matching powered by EmbeddingGemma-300M.

Describe a mood, scene, or feeling in natural language. TussyPlop converts it into embeddings and finds the most semantically similar colors from a curated library of ~150 colors.

## Stack

| Layer     | Tech                                                                                         |
| --------- | -------------------------------------------------------------------------------------------- |
| Framework | Flutter 3.9+ (Dart)                                                                          |
| AI Model  | [EmbeddingGemma-300M](https://huggingface.co/onnx-community/embeddinggemma-300m-ONNX) (ONNX) |
| Plugin    | `flutter_embedder` v0.1.7 (Rust FFI via `flutter_rust_bridge`)                               |
| Runtime   | ONNX Runtime v1.23.0 (`ort` crate `load-dynamic`)                                            |
| Platforms | Windows x64, Android                                                                         |

## How It Works

```
User Input → EmbeddingGemma → Query Embedding
                                    ↓
Color Library → Pre-computed Embeddings → Cosine Similarity → Top K Colors
```

1. **Startup**: Downloads model from HuggingFace (~300MB), pre-computes embeddings for all colors
2. **Query**: User text → embedding → cosine similarity search against color library
3. **Result**: Top K matching colors with scores, HEX/RGB/HSL values

## Setup

```bash
flutter pub get
```

### Windows

```bash
flutter build windows
# Copy ONNX Runtime DLL (REQUIRED)
.\scripts\post_build_windows.ps1
```

> ⚠️ **Windows requires `onnxruntime.dll` v1.23.0** alongside the exe. Each `flutter build windows` clears the Release directory. Run the post-build script after every build.

### Android

```bash
flutter build apk
```

> ONNX Runtime is bundled via Maven AAR automatically for Android.

## Project Structure

```
lib/
├── main.dart              # Entry point, platform-specific init
├── app.dart               # MaterialApp theme & config
├── models/
│   └── color_entry.dart   # Color data model with embedding
├── screens/
│   └── home_screen.dart   # Main UI (editor + saved palettes)
├── services/
│   ├── embedding_service.dart  # GemmaEmbedder + similarity search
│   └── palette_storage.dart    # SharedPreferences persistence
└── widgets/
    ├── color_swatch_card.dart  # Individual color display
    └── palette_strip.dart      # Horizontal color preview strip

assets/
└── color_library.json     # ~150 curated colors with descriptions

scripts/
└── post_build_windows.ps1 # Copies onnxruntime.dll to build output
```

## Known Issues & Fixes

### Plugin CMake Typo

`flutter_embedder` v0.1.7 has a typo in `windows/CMakeLists.txt`:

```diff
-set(flutter_embedding_bundled_libraries
+set(flutter_embedder_bundled_libraries
```

This prevents the DLL from being bundled. Fix is in `.plugin_symlinks` (gets overwritten on `flutter clean`).

### ONNX Runtime Version

`ort-sys-2.0.0-rc.11` requires `ORT_API_VERSION = 23` → ONNX Runtime **v1.23.0**.  
v1.20.x and below will crash with `OrtGetApiBase: GetProcAddress error 127`.
