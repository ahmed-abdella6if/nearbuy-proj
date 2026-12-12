import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// One guess from the model: which meal, and how sure it is (0..1).
class MealPrediction {
  final String key;
  final double confidence;

  const MealPrediction(this.key, this.confidence);
}

/// Runs the 10-meal model (assets/models/meals.tflite) on the phone.
///
/// Input: 224x224 RGB, raw pixel values 0-255 (the model normalizes itself).
/// Output: one probability per line of assets/models/meal_labels.txt.
class MealClassifier {
  static const _size = 224;
  static MealClassifier? _instance;

  final Interpreter _interpreter;
  final List<String> _labels;

  MealClassifier._(this._interpreter, this._labels);

  /// Loads the model once and reuses it.
  static Future<MealClassifier> load() async {
    if (_instance != null) return _instance!;
    final interpreter = await Interpreter.fromAsset('assets/models/meals.tflite');
    final labels = (await rootBundle.loadString('assets/models/meal_labels.txt'))
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    return _instance = MealClassifier._(interpreter, labels);
  }

  /// Returns all meals sorted from most to least likely.
  List<MealPrediction> classify(Uint8List imageBytes) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw const FormatException('Could not read this image');
    }
    final oriented = img.bakeOrientation(decoded);

    // Center-crop to a square, then resize to 224x224 (same as training).
    final side = math.min(oriented.width, oriented.height);
    final square = img.copyCrop(
      oriented,
      x: (oriented.width - side) ~/ 2,
      y: (oriented.height - side) ~/ 2,
      width: side,
      height: side,
    );
    final resized = img.copyResize(square, width: _size, height: _size, interpolation: img.Interpolation.linear);

    final input = Float32List(_size * _size * 3);
    var i = 0;
    for (var y = 0; y < _size; y++) {
      for (var x = 0; x < _size; x++) {
        final p = resized.getPixel(x, y);
        input[i++] = p.r.toDouble();
        input[i++] = p.g.toDouble();
        input[i++] = p.b.toDouble();
      }
    }

    final output = [List<double>.filled(_labels.length, 0)];
    _interpreter.run(input.reshape([1, _size, _size, 3]), output);

    final results = <MealPrediction>[
      for (var k = 0; k < _labels.length; k++) MealPrediction(_labels[k], output[0][k]),
    ]..sort((a, b) => b.confidence.compareTo(a.confidence));
    return results;
  }
}
