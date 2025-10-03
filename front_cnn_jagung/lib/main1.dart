import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import 'DashboardPage.dart'; // Tambahkan
import 'RiwayatPage.dart';
import 'Logo.dart'; // Tambahkan jika splash screen

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Prediksi Penyakit Jagung',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: Logo(), // <-- mulai dari splash logo
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});
  @override
  _MyHomePageState createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  Uint8List? _imageBytes;
  XFile? _pickedFile;
  final ImagePicker _picker = ImagePicker();
  String _prediction = '';
  String _confidence = '';
  bool _isLoading = false;
  final List<Widget> _messages = [];

  Future<void> _chooseImageSource() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(Icons.camera_alt_outlined, color: Colors.green.shade800),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: Colors.green.shade800),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _imageBytes = bytes;
          _pickedFile = pickedFile;
          _prediction = '';
          _confidence = '';
          _messages.add(_buildChatBubble(_imageBytes!, true));
        });
      }
    } catch (e) {
      print('Gagal mengambil gambar: $e');
    }
  }

  Future<void> _predictDisease() async {
    if (_pickedFile == null) return;
    setState(() => _isLoading = true);

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('http://127.0.0.1:5000/predict'),
      );

      request.files.add(await http.MultipartFile.fromBytes(
        'image',
        await _pickedFile!.readAsBytes(),
        filename: 'upload.jpg',
      ));

      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(responseData);
        final className = jsonData['class'] ?? 'Tidak diketahui';
        final conf = double.tryParse(jsonData['confidence'].toString())?.toStringAsFixed(2) ?? '0.00';
        final desc = jsonData['description'] ?? 'Deskripsi tidak tersedia';

        setState(() {
          _prediction = className;
          _confidence = conf;
          _messages.addAll([
            _buildChatBubble("🩺 Prediksi: $className", false),
            _buildChatBubble("📊 Akurasi: $conf%", false),
            _buildChatBubble("📋 $desc", false),
          ]);
        });
      } else {
        String errorMsg = 'Terjadi kesalahan (${response.statusCode})';
        try {
          final errorJson = jsonDecode(responseData);
          if (errorJson['error'] != null) errorMsg = errorJson['error'];
        } catch (_) {}

        setState(() {
          _prediction = errorMsg;
          _messages.add(_buildChatBubble(_prediction, false));
        });
      }
    } catch (e) {
      setState(() {
        _prediction = 'Error: $e';
        _messages.add(_buildChatBubble(_prediction, false));
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildChatBubble(dynamic content, bool isImage) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Align(
        alignment: isImage ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          decoration: BoxDecoration(
            color: isImage ? Colors.green.shade50 : Colors.green.shade100,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.green.shade200,
                blurRadius: 4,
                offset: const Offset(2, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.all(12),
          child: isImage
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(content, height: 150, width: 150, fit: BoxFit.cover),
                )
              : ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                  child: Text(content, style: const TextStyle(fontSize: 16)),
                ),
        ),
      ),
    );
  }

  Widget _buildInputSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: _chooseImageSource,
                icon: const Icon(Icons.image_search),
                label: const Text("Ambil Gambar"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 4,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _predictDisease,
                icon: const Icon(Icons.analytics),
                label: const Text("Prediksi"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade800,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 4,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [const Color(0xFFEFFFEF), Colors.green.shade100],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

  // Tombol kembali ke Dashboard di kiri atas
SafeArea(
  child: Align(
    alignment: Alignment.topLeft,
    child: Padding(
      padding: const EdgeInsets.only(top: 8.0, left: 12.0),
      child: IconButton(
        icon: const Icon(Icons.arrow_back, size: 28, color: Colors.green),
        onPressed: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => DashboardPage()),
          );
        },
      ),
    ),
  ),
),


          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 20),
                Text(
                  'Silahkan Unggah Daun Jagungnya!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Colors.green.shade900,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: _messages,
                  ),
                ),
                if (_isLoading)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: CircularProgressIndicator(color: Colors.green.shade700),
                  ),
                _buildInputSection(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
