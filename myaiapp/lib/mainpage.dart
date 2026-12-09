import 'package:material_ui/material_ui.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';

import 'homepage.dart';
import 'uploadpics.dart';
import 'cloud.dart';
import 'trainai.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  _MainPageState createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  int _currentPage = 0;

  final List<Widget> _pages = [HomePage(), UploadPics(), Cloud(), TrainAI()];

  Future<void> _openCamera() async {
    final XFile? captured = await _picker.pickImage(source: ImageSource.camera);
    if (captured != null) {
      setState(() {
        _imageFile = File(captured.path);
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
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text('Detect and Crop Plate Numbers'),
      ),

      body: _pages[_currentPage],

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
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ), //Index 0

          BottomNavigationBarItem(
            icon: Icon(Icons.folder_copy_rounded),
            label: 'Upload-Pics',
          ), //Index 1

          BottomNavigationBarItem(
            icon: Icon(Icons.cloud_upload),
            label: 'Cloud',
          ), //Index 2

          BottomNavigationBarItem(
            icon: Icon(Icons.settings_input_antenna),
            label: 'Train AI',
          ), //Index 3
        ],
      ),
    );
  }
}
