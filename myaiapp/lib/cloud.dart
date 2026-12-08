import 'package:material_ui/material_ui.dart';

class Cloud extends StatefulWidget {
  const Cloud({super.key});

  @override
  _CloudState createState() => _CloudState();
}

class _CloudState extends State<Cloud> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text('Upload to Cloud page')));
  }
}
