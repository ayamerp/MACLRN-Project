import 'package:flutter/material.dart';

void main(){
  runApp( AIApp() );
}

class AIApp extends StatefulWidget {
  const AIApp({super.key});

  @override
  State<AIApp> createState() => _AIAppState();
}

class _AIAppState extends State<AIApp> {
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
          onPressed: (){
            print('Camera button pressed');
          },
        ),

        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

        bottomNavigationBar: BottomNavigationBar(
          items: const [
            BottomNavigationBarItem(
            icon: Icon(Icons.folder_copy_rounded),
            label: 'Uploads',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.upload_file),
            label: 'Upload',
          ),


          ]
        ),

      ),


    );
  }
}