import 'package:material_ui/material_ui.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';

void main() {
  runApp(AIApp());
}

class AIApp extends StatefulWidget {
  const AIApp({super.key});

  @override
  State<AIApp> createState() => _AIAppState();
}

class _AIAppState extends State<AIApp> {
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  Future<void> _openCamera() async {
    final XFile? captured = await _picker.pickImage(source: ImageSource.camera);
    if (captured != null) {
      setState(() {
        _imageFile = File(captured.path);
      });
    }
  }

  void _openTrainingPage() {
    // Navigate to the training page
    print('Navigating to the training page');
  }

  void _openSendToCloud() {
    print("Navigating to send to cloud");
  }

  void _onItemTapped(int index) {
    if (index == 0) {
      // Navigate to the uploads page
      print('Navigating to the uploads page');
    } else if (index == 1) {
      _openSendToCloud();
    } else if (index == 2) {
      _openTrainingPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.blue,
          title: const Text('Detect and Crop Plate Numbers'),
        ),

        floatingActionButton: FloatingActionButton(
          child: const Icon(Icons.camera_alt),
          onPressed: () {
            print('Camera button pressed');
            _openCamera();
          },
        ),

        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

        bottomNavigationBar: BottomNavigationBar(
          //currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.folder_copy_rounded),
              label: 'Uploads',
            ), //Index 0

            BottomNavigationBarItem(
              icon: Icon(Icons.cloud_upload),
              label: 'Send to Cloud',
            ), //Index 1

            BottomNavigationBarItem(
              icon: Icon(Icons.settings_input_antenna),
              label: 'Train AI',
            ), //Index 2
          ],
        ),
      ),
    );
  }
}
