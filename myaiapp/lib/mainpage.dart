import 'package:material_ui/material_ui.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import 'homepage.dart';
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

  Future<void> _openCamera() async {
    final XFile? captured = await _picker.pickImage(source: ImageSource.camera);
    if (captured != null) {
      setState(() {
        _imageFile = File(captured.path);
        _currentPage = 0;
      });
    }
  }

  Future<void> _pickImage() async {
    final upload = await FilePicker.pickFiles();

    if (upload.isEmpty || upload.single.path != null) {
      setState(() {
        _imageFile = File(upload.single.path!);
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
    final pages = [HomePage(imageFile: _imageFile), Cloud(), TrainAI()];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text('Detect and Crop Plate Numbers'),
      ),

      body: Column(
        children: [
          Expanded(child: pages[_currentPage]),
          if (_currentPage == 0)
            ElevatedButton.icon(
              onPressed: _pickImage,
              icon: Icon(Icons.upload_file),
              label: Text('Upload Image'),
            ),
        ],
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
      ),
    );
  }
}
