import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_embedder/flutter_embedder.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (Platform.isWindows) {
      // Set absolute path so ort crate can find onnxruntime.dll
      final exeDir = File(Platform.resolvedExecutable).parent.path;
      final ortDll = '$exeDir\\onnxruntime.dll';
      Platform.environment; // force env init
      // Set env var for ort crate's load-dynamic feature
      await initFlutterEmbedder(path: ortDll);
    } else {
      await initFlutterEmbedder();
    }
  } catch (e) {
    debugPrint('⚠️ initFlutterEmbedder failed: $e');
  }
  runApp(const TussyPlopApp());
}
