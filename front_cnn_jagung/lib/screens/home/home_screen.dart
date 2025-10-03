import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:http_parser/http_parser.dart';
import '../auth/login_screen.dart';


import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../history/history_screen.dart';
import '../dashboard_screen.dart'; // This is likely your regular user dashboard
import '../admin/admin_dashboard_screen.dart'; // Import the admin dashboard

class AppColors {
  static const Color background = Color(0xFFF7F8FA);
  static const Color primary = Color(0xFF1B5E20);
  static const Color accent = Color(0xFF8BC34A);
  static const Color userBubble = Color(0xFF4CAF50);
  static const Color botBubble = Colors.white;
  static const Color primaryText = Color(0xFF212121);
  static const Color secondaryText = Color(0xFF757575);
  static const Color error = Color(0xFFD32F2F);

  static const Color cornStalkGreen = Color(0xFF66BB6A);
  static const Color cornLeafGreen = Color(0xFF8BC34A);
  static const Color cornKernelYellow = Color(0xFFFFC107);
  static const Color cornHusksBrown = Color(0xFF795548);
  static const Color cornLightBackground = Color(0xFFF0F4C3);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<Map<String, dynamic>> _messages = [];
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _addMessage(
        type: 'text',
        content:
            'Halo! Saya Hidayatul Ummi, asisten Anda untuk mendeteksi penyakit jagung. Silakan unggah gambar daun untuk dianalisis.',
        isUser: false,
      );
    });
  }

  void _addMessage({
    required String type,
    dynamic content,
    required bool isUser,
    Map<String, dynamic>? resultData,
  }) {
    final message = {
      'type': type,
      'content': content,
      'isUser': isUser,
      'resultData': resultData,
    };
    final newIndex = _messages.length;
    _messages.add(message);
    if (_listKey.currentState != null) {
      _listKey.currentState!.insertItem(
        newIndex,
        duration: const Duration(milliseconds: 400),
      );
    }
    _scrollToBottomAfterBuild();
  }

  void _scrollToBottomAfterBuild() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _chooseImageSource() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (context) => SafeArea(
            child: Wrap(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'Pilih Sumber',
                    style: GoogleFonts.manrope(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    'Ambil dari Kamera',
                    style: GoogleFonts.manrope(),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    'Pilih dari Galeri',
                    style: GoogleFonts.manrope(),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        imageQuality: 50,
        maxWidth: 1024,
      );

      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        _addMessage(type: 'image', content: bytes, isUser: true);
        await _predictDisease(pickedFile);
      }
    } catch (e) {
      _addMessage(
        type: 'error',
        content: 'Gagal mengambil gambar: ${e.toString()}',
        isUser: false,
      );
    }
  }

  Future<void> _predictDisease(XFile pickedFile) async {
    _addMessage(type: 'typing', isUser: false);

    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      if (token == null || token.isEmpty) {
        throw Exception('Sesi tidak valid. Silakan login kembali.');
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConstants.baseUrl}/predict'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['type'] = 'image';

      final fileBytes = await pickedFile.readAsBytes();
      final multipartFile = http.MultipartFile.fromBytes(
        'image',
        fileBytes,
        filename: pickedFile.name,
        contentType: MediaType('image', pickedFile.name.split('.').last),
      );
      request.files.add(multipartFile);

      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      _removeLastMessage();

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(responseData);
        _addMessage(
          type: 'result',
          isUser: false,
          resultData: {
            'className': jsonData['class'] ?? 'Tidak diketahui',
            'confidence':
                double.tryParse(jsonData['confidence'].toString()) ?? 0.0,
            'description':
                jsonData['description'] ?? 'Deskripsi tidak tersedia',
          },
        );
      } else {
        if (response.statusCode == 401) {
          throw Exception('Sesi Anda telah berakhir. Silakan login kembali.');
        } else {
          final errorJson = jsonDecode(responseData);
          throw Exception(
            errorJson['error'] ??
                'Gagal memproses gambar. Status: ${response.statusCode}',
          );
        }
      }
    } catch (e) {
      if (_messages.isNotEmpty && _messages.last['type'] == 'typing') {
        _removeLastMessage();
      }
      _addMessage(
        type: 'error',
        content: e.toString().replaceAll("Exception: ", ""),
        isUser: false,
      );
    }
  }

  void _removeLastMessage() {
    if (_messages.isNotEmpty && _listKey.currentState != null) {
      final lastIndex = _messages.length - 1;
      final removedItem = _messages.removeAt(lastIndex);
      _listKey.currentState!.removeItem(
        lastIndex,
        (context, animation) =>
            _buildMessageItem(removedItem, animation, isRemoving: true),
        duration: const Duration(milliseconds: 200),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Prediksi Penyakit Daun Jagung',
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: _buildDrawer(authProvider),
      body: CustomScrollView(
        slivers: [
          SliverList(
            delegate: SliverChildListDelegate([
              _buildTopInfoSection(),
              /* _buildHourlyInfoGrid(), */
              _buildSensorDataSection(),
              const SizedBox(height: 20),
            ]),
          ),
          SliverFillRemaining(
            hasScrollBody: true,
            child: Column(
              children: [
                Expanded(
                  child: AnimatedList(
                    key: _listKey,
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 20,
                    ),
                    initialItemCount: _messages.length,
                    itemBuilder: (context, index, animation) {
                      return _buildMessageItem(_messages[index], animation);
                    },
                  ),
                ),
                _buildUserInputBar(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavigationBar(
        context,
        authProvider,
      ), // Pass authProvider here
    );
  }

  Widget _buildTopInfoSection() {
    return Container(
      height: 300,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color.fromARGB(255, 144, 204, 76), AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.15,
              child: Image.asset(
                'assets/images/corn_illustration.jpg', // Make sure this path is correct, consider if it needs a leading '/' or not depending on your project structure.
                fit: BoxFit.cover,
                alignment: Alignment.center,
                errorBuilder:
                    (context, error, stackTrace) => const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selamat Datang!',
                  style: GoogleFonts.manrope(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Bantu Tanamanmu Tetap Sehat, Mulai dari Satu Klik!',
                  style: GoogleFonts.manrope(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorDataSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cornLightBackground,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildSensorDataItem('Kelembaban', '70%', isUp: false),
            _buildSensorDataItem('pH Tanah', '6.5', isUp: true),
            _buildSensorDataItem('Nutrisi', 'Optimal', isUp: null),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorDataItem(String title, String value, {bool? isUp}) {
    IconData? icon;
    Color? iconColor;
    if (isUp == true) {
      icon = Icons.arrow_upward_rounded;
      iconColor = AppColors.cornLeafGreen;
    } else if (isUp == false) {
      icon = Icons.arrow_downward_rounded;
      iconColor = AppColors.error;
    }

    return Column(
      children: [
        Text(
          title,
          style: GoogleFonts.manrope(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            if (icon != null) Icon(icon, size: 18, color: iconColor),
            Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryText,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBottomNavigationBar(
    BuildContext context,
    AuthProvider authProvider,
  ) {
    return Container(
      decoration: const BoxDecoration(color: Colors.white),
      child: BottomNavigationBar(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.secondaryText.withOpacity(0.6),
        showSelectedLabels: false,
        showUnselectedLabels: false,
        type: BottomNavigationBarType.fixed,
        currentIndex: 0, // Set current index to 0 to highlight home initially
        items: [
          BottomNavigationBarItem(
            icon: Text('🌽', style: GoogleFonts.manrope(fontSize: 28)),
            label: 'Beranda',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: 'Dasbor',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Riwayat Saya',
          ),
        ],
        onTap: (index) {
          switch (index) {
            case 0:
              // Already on home, or pop to first route if needed
              Navigator.popUntil(context, (route) => route.isFirst);
              break;
            case 1:
              // Dashboard button logic: navigate based on admin role
              if (authProvider.isAdmin) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdminDashboardScreen(),
                  ),
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DashboardScreen(),
                  ),
                );
              }
              break;
            case 2:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              );
              break;
          }
        },
      ),
    );
  }

  Drawer _buildDrawer(AuthProvider authProvider) {
    final String userName = authProvider.user?.name ?? '';
    final String userInitial =
        userName.isNotEmpty ? userName[0].toUpperCase() : '?';

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: AppColors.primary),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CircleAvatar(
                  backgroundColor: Colors.white,
                  radius: 30,
                  child: Text(
                    userInitial,
                    style: GoogleFonts.manrope(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  userName,
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_filled, color: AppColors.primary),
            title: Text('Beranda', style: GoogleFonts.manrope()),
            onTap: () {
              Navigator.pop(context);
              Navigator.popUntil(context, (route) => route.isFirst);
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.dashboard_rounded,
              color: AppColors.primary,
            ),
            title: Text('Dasbor', style: GoogleFonts.manrope()),
            onTap: () {
              Navigator.pop(context); 
              if (authProvider.isAdmin) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AdminDashboardScreen(),
                  ),
                );
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const DashboardScreen(),
                  ),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.history, color: AppColors.primary),
            title: Text('Riwayat Saya', style: GoogleFonts.manrope()),
            onTap: () {
              Navigator.pop(context);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.error),
            title: Text('Logout', style: GoogleFonts.manrope()),
            onTap: () {
                Navigator.pop(context);
                Provider.of<AuthProvider>(context, listen: false).logout();

                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              },
          ),
        ],
      ),
    );
  }

  Widget _buildMessageItem(
    Map<String, dynamic> message,
    Animation<double> animation, {
    bool isRemoving = false,
  }) {
    final isUser = message['isUser'] as bool;

    Widget bubble;
    switch (message['type']) {
      case 'text':
        bubble = _buildTextBubble(message['content']);
        break;
      case 'image':
        bubble = _buildUserImageBubble(message['content']);
        break;
      case 'result':
        bubble = _buildResultBubble(message['resultData']);
        break;
      case 'typing':
        bubble = _buildTypingIndicator();
        break;
      case 'error':
        bubble = _buildErrorBubble(message['content']);
        break;
      default:
        bubble = const SizedBox.shrink();
    }

    Widget messageLayout =
        isUser
            ? bubble
            : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const _BotAvatar(),
                const SizedBox(width: 12),
                Flexible(child: bubble),
              ],
            );

    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeIn),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.0, 0.5),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: Align(
            alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
            child: messageLayout,
          ),
        ),
      ),
    );
  }

  Widget _buildTextBubble(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.botBubble,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        text,
        style: GoogleFonts.manrope(color: AppColors.primaryText, height: 1.5),
      ),
    );
  }

  Widget _buildErrorBubble(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.error.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.error,
            size: 20,
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              text,
              style: GoogleFonts.manrope(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserImageBubble(Uint8List imageBytes) {
    return Container(
      margin: const EdgeInsets.only(left: 60),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.7,
      ),
      decoration: BoxDecoration(
        color: AppColors.userBubble,
        borderRadius: BorderRadius.circular(20),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.memory(imageBytes, fit: BoxFit.cover),
      ),
    );
  }

  Widget _buildResultBubble(Map<String, dynamic>? resultData) {
    if (resultData == null) return const SizedBox.shrink();

    final String className = resultData['className'];
    final double confidence = resultData['confidence'];
    final String description = resultData['description'];
    final confidenceColor =
        confidence > 75
            ? AppColors.primary
            : (confidence > 50 ? Colors.orange.shade800 : AppColors.error);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.botBubble,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            className,
            style: GoogleFonts.manrope(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: confidenceColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              "Keyakinan: ${(confidence).toStringAsFixed(1)}%",
              style: GoogleFonts.manrope(
                color: confidenceColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Divider(height: 24, thickness: 0.5),
          Text(
            description,
            style: GoogleFonts.manrope(
              color: AppColors.secondaryText,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.botBubble,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        "Menganalisis...",
        style: GoogleFonts.manrope(
          color: AppColors.secondaryText,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  Widget _buildUserInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEAECEF))),
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Center(
                  child: Text(
                    'Unggah gambar daun jagung...',
                    style: GoogleFonts.manrope(color: AppColors.secondaryText),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              height: 50,
              width: 50,
              child: ElevatedButton(
                onPressed: _chooseImageSource,
                style: ElevatedButton.styleFrom(
                  shape: const CircleBorder(),
                  padding: EdgeInsets.zero,
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  elevation: 2,
                ),
                child: const Icon(Icons.add_a_photo_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String label;
  final String value;

  const _InfoCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: AppColors.cornLightBackground,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: GoogleFonts.manrope(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.manrope(
              fontSize: 16,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _BotAvatar extends StatelessWidget {
  const _BotAvatar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.grass, color: AppColors.primary, size: 22),
    );
  }
}
