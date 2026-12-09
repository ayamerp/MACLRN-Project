import 'package:flutter/material.dart';
import 'services/api_service.dart';

class Cloud extends StatefulWidget {
  @override
  _CloudState createState() => _CloudState();
}

class _CloudState extends State<Cloud> {
  final ApiService api = ApiService();

  String status = "Not connected";

  Future<void> testConnection() async {
    try {
      final result = await api.healthCheck();

      print(result);

      setState(() {
        status = "Server: ${result['status']}";
      });
    } catch (e) {
      print("ERROR:");
      print(e);

      setState(() {
        status = e.toString();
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
        ],
      ),
    );
  }
}