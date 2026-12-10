import 'dart:io';
import 'dart:typed_data';
import 'dart:math' as math;

import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class DetectionResult {
  final bool found;
  final double confidence;
  final File? croppedFile;
  final int inferenceMs;

  DetectionResult({
    required this.found,
    required this.confidence,
    required this.croppedFile,
    required this.inferenceMs,
  });
}

class PlateDetector {
  static const int inputSize = 640;
  static const double confThreshold = 0.25;
  static const double cropMargin = 0.10;

  final Interpreter _interpreter;

  PlateDetector._(this._interpreter);

  static Future<PlateDetector> load() async {
    final interpreter = await Interpreter.fromAsset(
      'assets/models/detector.tflite',
    );
    return PlateDetector._(interpreter);
  }

  void close() => _interpreter.close();

  Future<DetectionResult> detect(File imageFile) async {
    final stopwatch = Stopwatch()..start();

    final bytes = await imageFile.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw Exception('Could not decode image');
    }
    final oriented = img.bakeOrientation(decoded);

    final origW = oriented.width;
    final origH = oriented.height;
    final scale = math.min(inputSize / origW, inputSize / origH);
    final newW = (origW * scale).round();
    final newH = (origH * scale).round();
    final padX = ((inputSize - newW) / 2).floor();
    final padY = ((inputSize - newH) / 2).floor();

    final resized = img.copyResize(oriented, width: newW, height: newH);
    final canvas = img.Image(width: inputSize, height: inputSize);
    img.fill(canvas, color: img.ColorRgb8(114, 114, 114));
    img.compositeImage(canvas, resized, dstX: padX, dstY: padY);

    final input = Float32List(1 * 3 * inputSize * inputSize);
    int idx = 0;
    for (int c = 0; c < 3; c++) {
      for (int y = 0; y < inputSize; y++) {
        for (int x = 0; x < inputSize; x++) {
          final p = canvas.getPixel(x, y);
          final v = c == 0 ? p.r : (c == 1 ? p.g : p.b);
          input[idx++] = v / 255.0;
        }
      }
    }
    final inputTensor = input.reshape([1, 3, inputSize, inputSize]);
    final output = List.filled(1 * 5 * 8400, 0.0).reshape([1, 5, 8400]);

    _interpreter.run(inputTensor, output);

    double bestScore = -1;
    double bestCx = 0, bestCy = 0, bestW = 0, bestH = 0;
    for (int k = 0; k < 8400; k++) {
      final score = output[0][4][k] as double;
      if (score > bestScore) {
        bestScore = score;
        bestCx = output[0][0][k] as double;
        bestCy = output[0][1][k] as double;
        bestW = output[0][2][k] as double;
        bestH = output[0][3][k] as double;
      }
    }

    bestCx *= inputSize;
    bestCy *= inputSize;
    bestW *= inputSize;
    bestH *= inputSize;

    stopwatch.stop();

    if (bestScore < confThreshold) {
      return DetectionResult(
        found: false,
        confidence: bestScore,
        croppedFile: null,
        inferenceMs: stopwatch.elapsedMilliseconds,
      );
    }

    final x1 = (bestCx - bestW / 2 - padX) / scale;
    final y1 = (bestCy - bestH / 2 - padY) / scale;
    final x2 = (bestCx + bestW / 2 - padX) / scale;
    final y2 = (bestCy + bestH / 2 - padY) / scale;

    final mx = (x2 - x1) * cropMargin;
    final my = (y2 - y1) * cropMargin;

    final cropX1 = (x1 - mx).clamp(0, origW - 1).round();
    final cropY1 = (y1 - my).clamp(0, origH - 1).round();
    final cropX2 = (x2 + mx).clamp(0, origW - 1).round();
    final cropY2 = (y2 + my).clamp(0, origH - 1).round();

    final crop = img.copyCrop(
      oriented,
      x: cropX1,
      y: cropY1,
      width: math.max(1, cropX2 - cropX1),
      height: math.max(1, cropY2 - cropY1),
    );

    final encodedBytes = img.encodePng(crop);

    final croppedFile = await File('${imageFile.path}_cropped.png')
        .create(recursive: true);

    await croppedFile.writeAsBytes(encodedBytes);

    return DetectionResult(
      found: true,
      confidence: bestScore,
      croppedFile: croppedFile,
      inferenceMs: stopwatch.elapsedMilliseconds,
    );
  }
}
