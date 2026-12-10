import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'plate_detector.dart';
import 'plate_classifier.dart';
import 'cloud.dart';

class HomePage extends StatefulWidget {
  final File? imageFile;

  const HomePage({super.key, this.imageFile});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  PlateDetector? _detector;
  PlateClassifier? _classifier;

  bool _loadingModel = true;
  bool _running = false;

  DetectionResult? _result;
  PlateClassificationResult? _classificationResult;

  String? _lastProcessedPath;
  String? _modelError;
  String? _processingError;

  // Load both TFLite models.
  Future<void> _loadModels() async {
    PlateDetector? detector;

    try {
      detector = await PlateDetector.load();
      final classifier = await PlateClassifier.load();

      if (!mounted) {
        detector.close();
        classifier.close();
        return;
      }

      setState(() {
        _detector = detector;
        _classifier = classifier;
        _loadingModel = false;
      });

      _maybeRunDetection();
    } catch (e) {
      detector?.close();

      if (!mounted) return;

      setState(() {
        _loadingModel = false;
        _modelError = e.toString();
      });
    }
  }

  // Run YOLO detection first, then classify the detected crop.
  Future<void> _maybeRunDetection() async {
    final file = widget.imageFile;

    if (file == null || _detector == null || _classifier == null) {
      return;
    }

    if (_lastProcessedPath == file.path) return;

    _lastProcessedPath = file.path;

    setState(() {
      _running = true;
      _result = null;
      _classificationResult = null;
      _processingError = null;
    });

    try {
      // Stage 1: Detect and crop the license plate.
      final detection = await _detector!.detect(file);

      PlateClassificationResult? classification;

      // Stage 2: Classify the crop if a plate was detected.
      if (detection.found && detection.croppedFile != null) {
        classification = await _classifier!.classify(detection.croppedFile!);
      }

      if (!mounted) return;

      setState(() {
        _result = detection;
        _classificationResult = classification;
        _running = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _running = false;
        _processingError = e.toString();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.imageFile != null) {
      _maybeRunDetection();
    }
    _loadModels();
  }

  @override
  void dispose() {
    _detector?.close();
    _classifier?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageFile == null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.blue,
          title: const Text('Detect and Crop Plate Numbers'),
        ),
        body: Center(
          child: Text(
            'Take a photo of a plate or upload an image to get started',
          ),
        ),
      );
    }

    if (_loadingModel || _running) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_modelError != null) {
      return Scaffold(
        body: Center(child: Text('Could not load models: $_modelError')),
      );
    }

    if (_processingError != null) {
      return Scaffold(
        body: Center(child: Text('Processing failed: $_processingError')),
      );
    }

    final result = _result;

    if (result == null) {
      return const Scaffold(body: Center(child: Text('No result yet')));
    }

    final classification = _classificationResult;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text('Detect and Crop Plate Numbers'),
      ),

      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.file(widget.imageFile!, height: 220, fit: BoxFit.contain),

                const SizedBox(height: 16),

                if (result.found && result.croppedFile != null) ...[
                  Text(
                    'Plate found '
                    '(confidence ${(result.confidence * 100).toStringAsFixed(1)}%)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  Image.file(
                    result.croppedFile!,
                    width: 200,
                    height: 140,
                    fit: BoxFit.contain,
                  ),

                  const SizedBox(height: 16),

                  if (classification != null) ...[
                    const Text(
                      'Classification',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      classification.label.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Text(
                      'Confidence: '
                      '${(classification.confidence * 100).toStringAsFixed(2)}%',
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Private: '
                      '${(classification.probabilities[0] * 100).toStringAsFixed(2)}%',
                    ),

                    Text(
                      'Public: '
                      '${(classification.probabilities[1] * 100).toStringAsFixed(2)}%',
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Classifier inference: '
                      '${classification.inferenceMs} ms',
                    ),
                  ],
                ] else
                  const Text(
                    'No plate found - retake photo',
                    style: TextStyle(color: Colors.red),
                  ),

                const SizedBox(height: 8),

                Text('Detector inference: ${result.inferenceMs} ms'),

                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => Cloud(
                          imgToCloud: result.croppedFile,
                          label: classification!.label,
                        ),
                      ),
                    );
                  },
                  icon: Icon(Icons.cloud_upload),
                  label: Text('Upload to Cloud'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
