import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;

import 'plate_detector.dart';

class HomePage extends StatefulWidget {
  final File? imageFile;

  const HomePage({super.key, this.imageFile});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  PlateDetector? _detector;
  bool _loadingModel = true;
  bool _running = false;
  DetectionResult? _result;
  String? _lastProcessedPath;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    final detector = await PlateDetector.load();
    if (!mounted) return;
    setState(() {
      _detector = detector;
      _loadingModel = false;
    });
    _maybeRunDetection();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.imageFile != null &&
        widget.imageFile!.path != oldWidget.imageFile?.path) {
      _maybeRunDetection();
    }
  }

  Future<void> _maybeRunDetection() async {
    final file = widget.imageFile;
    if (file == null || _detector == null) return;
    if (_lastProcessedPath == file.path) return;
    _lastProcessedPath = file.path;
    setState(() {
      _running = true;
      _result = null;
    });
    final result = await _detector!.detect(file);
    if (!mounted) return;
    setState(() {
      _running = false;
      _result = result;
    });
  }

  @override
  void dispose() {
    _detector?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageFile == null) {
      return Scaffold(
        body: Column(
          children: [
            Text('Take a photo of a plate or upload an image to get started'),
          ],
        ),
      );
    }
    if (_loadingModel || _running) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final result = _result;
    if (result == null) {
      return const Scaffold(body: Center(child: Text('No result yet')));
    }
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.file(widget.imageFile!, height: 220),
              const SizedBox(height: 16),
              if (result.found && result.crop != null) ...[
                Text(
                  'Plate found (confidence ${result.confidence.toStringAsFixed(2)})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Image.memory(
                  Uint8List.fromList(img.encodeJpg(result.crop!)),
                  height: 140,
                ),
              ] else
                const Text(
                  'No plate found - retake photo',
                  style: TextStyle(color: Colors.red),
                ),
              const SizedBox(height: 8),
              Text('Inference: ${result.inferenceMs} ms'),
            ],
          ),
        ),
      ),
    );
  }
}
