// ================================
// Flutter app: AI Image Analyzer
// Works on Web, Android, iOS
// ================================

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

// ---------- ROOT WIDGET ----------
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AI Image Analyzer',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const ImageAnalyzerScreen(),
    );
  }
}

// ---------- MAIN SCREEN ----------
class ImageAnalyzerScreen extends StatefulWidget {
  const ImageAnalyzerScreen({super.key});

  @override
  State<ImageAnalyzerScreen> createState() => _ImageAnalyzerScreenState();
}

// ---------- STATE CLASS ----------
class _ImageAnalyzerScreenState extends State<ImageAnalyzerScreen> {
  Uint8List? _imageBytes; // Image bytes for Web & Mobile
  String _result = '';     // Backend prediction

  // ---------- PICK IMAGE ----------
  Future<void> _pickImage() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true, // Needed for Web to get bytes
    );

    if (result != null && result.files.single.bytes != null) {
      setState(() {
        _imageBytes = result.files.single.bytes!;
      });
    }
  }

  // ---------- ANALYZE IMAGE ----------
  Future<void> _analyzeImage() async {
    if (_imageBytes == null) return;

    // Convert bytes to base64
    String base64Image = base64Encode(_imageBytes!);

    // Prepare JSON body
    final body = jsonEncode({'image_base64': base64Image});

    // Backend endpoint (replace with your Render URL)
    final url = Uri.parse(
        'https://flutter-ai-app.onrender.com/analyze_image'); // << Replace with your Render URL

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: body,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _result = data['result']['prediction'];
        });
      } else {
        setState(() {
          _result = 'Error: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _result = 'Network Error: $e';
      });
    }
  }

  // ---------- BUILD UI ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Image Analyzer')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Show selected image
            if (_imageBytes != null)
              kIsWeb
                  ? Image.memory(_imageBytes!, height: 200)
                  : Image.memory(_imageBytes!, height: 200), // works for Mobile too
            const SizedBox(height: 20),

            // Pick Image Button
            ElevatedButton(
              onPressed: _pickImage,
              child: const Text('Pick Image'),
            ),
            const SizedBox(height: 10),

            // Analyze Button
            ElevatedButton(
              onPressed: _analyzeImage,
              child: const Text('Analyze Image'),
            ),
            const SizedBox(height: 20),

            // Display backend result
            Text(
              _result,
              style: const TextStyle(fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }
}
