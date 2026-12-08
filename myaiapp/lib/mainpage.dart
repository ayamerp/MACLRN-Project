import 'package:material_ui/material_ui.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';

import 'homepage.dart';
import 'uploadpics.dart';
import 'cloud.dart';
import 'trainai.dart';

class MainPage extends StatefulWidget {
  @override
  _MainPageState createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  int _currentPage = 0;

  Future<void> _openCamera() async {
    final XFile? captured = await _picker.pickImage(source: ImageSource.camera);
    if (captured != null) {
      setState(() {
        _imageFile = File(captured.path);
        _currentPage = 0;
      });
    }
  }

  void _navigateToPage(int index) {
    setState(() {
      _currentPage = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(imageFile: _imageFile),
      UploadPics(),
      Cloud(),
      TrainAI(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text('Detect and Crop Plate Numbers'),
      ),

      body: pages[_currentPage],

      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.camera_alt),
        onPressed: () {
          print('Camera button pressed');
          _openCamera();
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentPage,
        onTap: _navigateToPage,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.folder_copy_rounded),
            label: 'Upload-Pics',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.cloud_upload),
            label: 'Cloud',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_input_antenna),
            label: 'Train AI',
          ),
        ],
      ),
    );
  }
}
