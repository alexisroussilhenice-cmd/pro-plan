import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// The GLSL programs bundled with the app (see `shaders/` and pubspec).
enum AppShader {
  nightMist('shaders/night_mist.frag'),
  goldFoil('shaders/gold_foil.frag');

  const AppShader(this.assetKey);

  final String assetKey;
}

/// Loads each fragment program once and shares it.
///
/// A program that fails to load (old GPU, test environment) resolves to
/// `null`: callers then fall back to a plain rendering instead of crashing.
abstract final class ShaderLibrary {
  static final Map<AppShader, Future<ui.FragmentProgram?>> _programs = {};

  static Future<ui.FragmentProgram?> load(AppShader shader) {
    return _programs.putIfAbsent(shader, () async {
      try {
        return await ui.FragmentProgram.fromAsset(shader.assetKey);
      } on Object catch (error) {
        debugPrint('Shader ${shader.name} unavailable: $error');
        return null;
      }
    });
  }

  /// Starts compiling every shader, typically during the splash screen, so
  /// the first frame that needs one does not stutter.
  static Future<void> warmUp() =>
      Future.wait(AppShader.values.map(load)).then((_) {});
}
