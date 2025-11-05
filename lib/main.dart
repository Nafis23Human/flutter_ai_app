// ================================
// Flutter app: AI Image Analyzer
// Connects to deployed FastAPI on Render
// ================================

import 'dart:convert';
import 'dart:typed_data';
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
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
      ),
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
  Uint8List? _imageBytes; // Image bytes for file handling
  String _result = 'No image selected.';
  bool _isLoading = false;

  // 🛑 FINAL API LINK: This is your live Render endpoint.
  final String _apiUrl = 'https://flutter-ai-app.onrender.com/analyze_image';

  // ---------- PICK IMAGE FUNCTION ----------
  Future<void> _pickImage() async {
    // Reset state before picking a new image
    setState(() {
      _imageBytes = null;
      _result = 'No image selected.';
      _isLoading = false;
    });

    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true, // Crucial for getting the byte data needed for the API
    );

    if (result != null && result.files.single.bytes != null) {
      setState(() {
        _imageBytes = result.files.single.bytes!;
        _result = 'Image selected. Click "Analyze Image" to call the AI.';
      });
    }
  }

  // ---------- ANALYZE IMAGE FUNCTION ----------
  Future<void> _analyzeImage() async {
    if (_imageBytes == null || _isLoading) return;

    // Set loading state
    setState(() {
      _isLoading = true;
      _result = 'Analyzing image with Gemini AI...';
    });

    try {
      // 1. Convert image bytes to base64 string
      String base64Image = base64Encode(_imageBytes!);

      // 2. Prepare JSON body (matching the FastAPI model)
      final body = jsonEncode({'image_base64': base64Image});
      final url = Uri.parse(_apiUrl);

      // 3. Send POST request
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: body,
      );
      
      if (response.statusCode == 200) {
        // 4. Decode the response
        final data = jsonDecode(response.body);
        
        setState(() {
          // 🛑 FIX: Access the 'reply' key, which the Python backend (main.py) returns.
          _result = data['reply'] ?? 'Analysis complete, but the server response was empty.';
        });
      } else {
        setState(() {
          _result = 'Error ${response.statusCode}: Could not process request. Body: ${response.body}';
        });
      }
    } catch (e) {
      setState(() {
        _result = 'Network/Client Error: $e. Check server status or URL.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // ---------- BUILD UI ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Image Analyzer'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image Display Area
              Container(
                height: 300,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.indigo.shade200, width: 2),
                ),
                alignment: Alignment.center,
                child: _imageBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          _imageBytes!, 
                          fit: BoxFit.contain,
                        ),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image, size: 60, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('Select an image to analyze', style: TextStyle(color: Colors.grey, fontSize: 16)),
                        ],
                      ),
              ),
              const SizedBox(height: 30),

              // Button Group
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.file_upload),
                      label: const Text('Pick Image'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _imageBytes != null && !_isLoading ? _analyzeImage : null,
                      icon: _isLoading 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.psychology),
                      label: Text(_isLoading ? 'Analyzing...' : 'Analyze Image'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Result Display
              const Text(
                'AI Analysis Result:',
                style: TextStyle(
                  fontSize: 18, 
                  fontWeight: FontWeight.bold, 
                  color: Colors.indigo
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 100),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.teal.shade200),
                ),
                child: SelectableText(
                  _result.isEmpty ? 'Waiting for an image and analysis...' : _result,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}