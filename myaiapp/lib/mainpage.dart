import 'package:material_ui/material_ui.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import 'homepage.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  _MainPageState createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final ImagePicker _picker = ImagePicker();

  Future<File?> _openCamera() async {
    final XFile? captured = await _picker.pickImage(source: ImageSource.camera);
    if (captured != null) {
      return File(captured.path);
    }
    return null;
  }

  Future<File?> _pickImage() async {
    final upload = await FilePicker.pickFiles();

    if (upload.isEmpty) {
      return null;
    }

    return File(upload.single.path!);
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
            Text('Take a photo of a plate or upload an image to get started'),
            ElevatedButton.icon(
              onPressed: () async {
                final File? sendFile;
                sendFile = await _pickImage();

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HomePage(imageFile: sendFile),
                  ),
                );
              },
              icon: Icon(Icons.upload_file),
              label: Text('Upload Image'),
            ),
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.camera_alt),
        onPressed: () async {
          final File? sendFile;
          sendFile = await _openCamera();

          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => HomePage(imageFile: sendFile)),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      /*
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentPage,
        onTap: _navigateToPage,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.cloud_upload),
            label: 'Upload To Cloud',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_input_antenna),
            label: 'Train AI',
          ),

        ],
      ), */
    );
  }
}
