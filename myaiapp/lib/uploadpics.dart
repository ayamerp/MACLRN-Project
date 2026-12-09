import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import 'plate_detector.dart';

class UploadPics extends StatefulWidget {
  final File? externalImage;
  final int? externalImageTrigger;

  const UploadPics({super.key, this.externalImage, this.externalImageTrigger});

  @override
  State<UploadPics> createState() => _UploadPicsState();
}

class _UploadPicsState extends State<UploadPics> {
  final ImagePicker _picker = ImagePicker();
  PlateDetector? _detector;

  Uint8List? _croppedBytes;
  String? _errorMessage;
  bool _isLoadingModel = true;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _initDetector();
  }

  @override
  void didUpdateWidget(covariant UploadPics oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.externalImage != null &&
        widget.externalImageTrigger != oldWidget.externalImageTrigger) {
      _runDetectionOnFile(widget.externalImage!);
    }
  }

  Future<void> _initDetector() async {
    try {
      final detector = await PlateDetector.load();
      if (!mounted) {
        detector.close();
        return;
      }
      setState(() {
        _detector = detector;
        _isLoadingModel = false;
      });
      if (widget.externalImage != null) {
        await _runDetectionOnFile(widget.externalImage!);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingModel = false;
        _errorMessage = 'Failed to load plate detector: $e';
      });
    }
  }

  @override
  void dispose() {
    _detector?.close();
    super.dispose();
  }

  Future<void> _pickAndDetectPlate() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    await _runDetectionOnFile(File(picked.path));
  }

  Future<void> _runDetectionOnFile(File file) async {
    final detector = _detector;
    if (detector == null) {
      setState(() {
        _errorMessage = 'Plate detector is not ready yet.';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _croppedBytes = null;
    });

    try {
      final result = await detector.detect(file);
      if (!mounted) return;

      if (!result.found || result.crop == null) {
        setState(() {
          _errorMessage =
              'No license plate detected (confidence: ${(result.confidence * 100).toStringAsFixed(1)}%). Please try another photo.';
        });
        return;
      }

      final jpgBytes = Uint8List.fromList(
        img.encodeJpg(result.crop!, quality: 90),
      );
      setState(() {
        _croppedBytes = jpgBytes;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Error processing image: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isLoadingModel || _isProcessing)
                const CircularProgressIndicator(),
              if (!_isLoadingModel && !_isProcessing && _croppedBytes != null)
                Image.memory(_croppedBytes!, height: 180, fit: BoxFit.contain),
              if (!_isLoadingModel && !_isProcessing && _errorMessage != null)
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: (_isLoadingModel || _isProcessing)
                    ? null
                    : _pickAndDetectPlate,
                child: Text(
                  _errorMessage != null
                      ? 'Try Another Photo'
                      : 'Select Car Photo',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
