import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:neo_messaging_app/services/api_service.dart';

class AndroidHomePage extends StatefulWidget {
  @override
  _AndroidHomePageState createState() => _AndroidHomePageState();
}

class _AndroidHomePageState extends State<AndroidHomePage> {
  String windowsIp = 'http://192.168.215.225:8080';
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _controller2 = TextEditingController();
  String _receivedMessage = '';
  String _uploadStatus = '';

  Future<void> updateIp() async {
    setState(() {
      windowsIp = "http://${_controller2.text}:8080";
    });
  }

  login() async {
    final String = await ApiService.sendData(
        ipAddress: 'http://192.168.215.225:8080',
        body: {'neo_id': "arsajhBuK4", 'pin': "12345"});
    print(String);

  }

  Future<void> sendData() async {
    final textToSend = _controller.text;
    final response = await http.post(
      Uri.parse('$windowsIp/send'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'message': textToSend}),
    );
    print('Send response: ${response.body}');
  }

  Future<void> receiveData() async {
    final response = await http.get(Uri.parse('$windowsIp/receive'));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        _receivedMessage = data['message'] ?? '';
      });
    } else {
      print('Failed to receive data');
    }
  }

  Future<void> sendFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles();

    if (result != null) {
      File file = File(result.files.single.path!);
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$windowsIp/upload'),
      );

      request.files.add(
        await http.MultipartFile.fromPath('file', file.path),
      );

      try {
        var response = await request.send();

        if (response.statusCode == 200) {
          setState(() {
            _uploadStatus = 'File sent successfully';
          });
        } else {
          setState(() {
            _uploadStatus =
                'Failed to send file. Status: ${response.statusCode}';
          });
        }
      } catch (e) {
        setState(() {
          _uploadStatus = 'Error sending file: $e';
        });
      }
    } else {
      print('No file selected');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Android ↔ Windows Comm')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextField(
                controller: _controller2,
                decoration: const InputDecoration(
                  labelText: 'Enter IP address',
                  border: OutlineInputBorder(),
                ),
              ),
              ElevatedButton(
                onPressed: updateIp,
                child: Text('Update IP'),
              ),
              TextField(
                controller: _controller,
                decoration: const InputDecoration(
                  labelText: 'Enter message to send',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: login,
                child: Text('Send to Windows'),
              ),
              ElevatedButton(
                onPressed: receiveData,
                child: Text('Receive from Windows'),
              ),
              SizedBox(height: 20),
              Text('Received message: $_receivedMessage'),
              Divider(),
              ElevatedButton(
                onPressed: sendFile,
                child: Text('Send File to Windows'),
              ),
              Text('Upload Status: $_uploadStatus'),
            ],
          ),
        ),
      ),
    );
  }
}
