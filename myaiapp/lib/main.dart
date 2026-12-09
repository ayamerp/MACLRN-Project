import 'package:material_ui/material_ui.dart';

import 'mainpage.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI App',
      debugShowCheckedModeBanner: false,
      home: MainPage(),
    );
  }
}
