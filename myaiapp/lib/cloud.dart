import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import 'services/api_service.dart';

class Cloud extends StatefulWidget {
  const Cloud({super.key});

  @override
  _CloudState createState() => _CloudState();
}

class _CloudState extends State<Cloud> {
  final ApiService api = ApiService();
  final ImagePicker picker = ImagePicker();

  String status = "Not connected";
  XFile? selectedImage;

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

  Future<void> pickImage() async {
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        selectedImage = image;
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
        "unlabeled",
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

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(status),

          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: testConnection,
            child: const Text("Connect to Server"),
          ),

          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: pickImage,
            child: const Text("Select Image"),
          ),

          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: uploadImage,
            child: const Text("Upload Image"),
          ),
        ],
      ),
    );
  }
}
