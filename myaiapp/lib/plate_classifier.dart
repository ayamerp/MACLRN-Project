import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class PlateClassificationResult {
  final String label;
  final double confidence;
  final List<double> probabilities;
  final int inferenceMs;

  PlateClassificationResult({
    required this.label,
    required this.confidence,
    required this.probabilities,
    required this.inferenceMs,
  });
}

class PlateClassifier {
  static const int inputSize = 224;

  // Must match the class order used when training ResNet18.
  static const List<String> classNames = ['private', 'public'];

  // ImageNet normalization values used during training.
  static const List<double> mean = [0.485, 0.456, 0.406];

  static const List<double> std = [0.229, 0.224, 0.225];

  final Interpreter _interpreter;

  PlateClassifier._(this._interpreter);

  static Future<PlateClassifier> load() async {
    final interpreter = await Interpreter.fromAsset(
      'assets/models/classifier.tflite', //AHHH dito pala ifefeed ung model amp
    );

    return PlateClassifier._(interpreter);
  }

  Future<PlateClassificationResult> classify(File croppedFile) async {
    final stopwatch = Stopwatch()..start();

    // Read and decode the cropped license plate image.
    final bytes = await croppedFile.readAsBytes();
    final decoded = img.decodeImage(bytes);

    if (decoded == null) {
      throw Exception('Could not decode cropped license plate image');
    }

    final oriented = img.bakeOrientation(decoded);

    // Resize to 224x224, matching the classifier's evaluation input.
    final resized = img.copyResize(
      oriented,
      width: inputSize,
      height: inputSize,
      interpolation: img.Interpolation.linear,
    );

    // The model expects NCHW input: [1, 3, 224, 224].
    // Store all red values, then green, then blue.
    final input = Float32List(3 * inputSize * inputSize);

    for (int y = 0; y < inputSize; y++) {
      for (int x = 0; x < inputSize; x++) {
        final pixel = resized.getPixel(x, y);

        final red = pixel.r.toDouble() / 255.0;
        final green = pixel.g.toDouble() / 255.0;
        final blue = pixel.b.toDouble() / 255.0;

        final pixelIndex = y * inputSize + x;

        input[pixelIndex] = (red - mean[0]) / std[0];

        input[inputSize * inputSize + pixelIndex] = (green - mean[1]) / std[1];

        input[2 * inputSize * inputSize + pixelIndex] =
            (blue - mean[2]) / std[2];
      }
    }

    final inputTensor = input.reshape([1, 3, inputSize, inputSize]);

    // Model output shape: [1, 2].
    final output = Float32List(2).reshape([1, 2]);

    _interpreter.run(inputTensor, output);

    stopwatch.stop();

    // The model returns logits. Convert them to probabilities with softmax.
    final logits = output[0].cast<double>();
    final maxLogit = logits.reduce((a, b) => math.max(a, b).toDouble());
    //Not too sure

    final exponentials = (logits as List<double>)
        .map((value) => math.exp(value - maxLogit))
        .toList();

    final sum = exponentials.reduce((a, b) => a + b);

    final probabilities = exponentials.map((value) => value / sum).toList();

    // Find the class with the highest probability.
    int predictedIndex = 0;

    for (int i = 1; i < probabilities.length; i++) {
      if (probabilities[i] > probabilities[predictedIndex]) {
        predictedIndex = i;
      }
    }
    //print("Check at line 119");
    return PlateClassificationResult(
      label: classNames[predictedIndex],
      confidence: probabilities[predictedIndex],
      probabilities: probabilities,
      inferenceMs: stopwatch.elapsedMilliseconds,
    );
  }

  void close() {
    _interpreter.close();
  }
}
