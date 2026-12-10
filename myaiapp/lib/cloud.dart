import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import 'dart:io';

import 'services/api_service.dart';
import 'mainpage.dart';

class Cloud extends StatefulWidget {
  final File? imgToCloud;
  final String? label;

  const Cloud({super.key, this.imgToCloud, this.label});

  @override
  _CloudState createState() => _CloudState();
}

class _CloudState extends State<Cloud> {
  final ApiService api = ApiService();

  String status = "Not connected";
  XFile? selectedImage;
  String? imgLabel;

  Future<void> testConnection() async {
    try {
      final result = await api.healthCheck();

      setState(() {
        status = "Server: ${result['status']}";
      });
    } catch (e) {
      setState(() {
        status = e.toString();
      });
    }
  }

  Future<void> uploadImage() async {
    if (selectedImage == null) {
      setState(() {
        status = "No image selected";
      });
      return;
    }

    try {
      final result = await api.uploadLabel(
        selectedImage!.path,
        imgLabel!,
        corrected: false,
      );

      setState(() {
        status = "Uploaded: ${result['name']}";
      });

      print(result);
    } catch (e) {
      setState(() {
        status = "Upload failed: $e";
      });
    }
  }

  void _startCloud() async {
    await testConnection();
    await uploadImage();
  }

  @override
  void initState() {
    super.initState();
    final file = widget.imgToCloud;
    final label = widget.label;

    if (file != null) {
      selectedImage = XFile(file.path);
      imgLabel = label;
    }
    _startCloud();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text('Detect and Crop Plate Numbers'),
      ),

      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(status),

            Image.file(
              widget.imgToCloud!,
              width: 200,
              height: 140,
              fit: BoxFit.contain,
            ),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => MainPage()),
                );
              },
              icon: Icon(Icons.home),
              label: Text('Back To Home?'),
            ),
          ],
        ),
      ),
    );
  }
}
