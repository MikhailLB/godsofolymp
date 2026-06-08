import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Decodes and caches [ui.Image] sprites for the game canvas.
class ImageStore {
  ImageStore._();
  static final ImageStore instance = ImageStore._();

  final Map<String, ui.Image> _cache = {};

  ui.Image? get(String asset) => _cache[asset];

  bool get isEmpty => _cache.isEmpty;

  Future<ui.Image> load(String asset) async {
    final cached = _cache[asset];
    if (cached != null) return cached;
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    final image = frame.image;
    _cache[asset] = image;
    return image;
  }

  Future<void> loadAll(Iterable<String> assets) async {
    await Future.wait(assets.toSet().map(load));
  }
}
